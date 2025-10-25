;; title: MetaVersePlots
;; version: 1.0.0
;; summary: Buy parcels in metaverse gaming worlds where location determines in-game advantages
;; description: A smart contract for managing virtual land parcels with location-based attributes
;; that affect resource generation and in-game advantages

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-owned (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-not-owner (err u104))
(define-constant err-invalid-coordinates (err u105))
(define-constant err-invalid-price (err u106))

;; Maximum coordinate values for the metaverse grid
(define-constant max-coordinate u10000)

;; data vars
(define-data-var base-plot-price uint u1000000) ;; Base price in microSTX (1 STX = 1,000,000 microSTX)
(define-data-var total-plots-sold uint u0)

;; data maps

;; Map to store plot ownership and attributes
;; Each plot is identified by its x,y coordinates
(define-map plots
  { x: uint, y: uint }
  {
    owner: principal,
    purchase-price: uint,
    resource-type: (string-ascii 20),
    resource-rate: uint,
    advantage-multiplier: uint,
    last-claimed: uint
  }
)

;; Map to track plots owned by each user
(define-map user-plots
  principal
  (list 100 { x: uint, y: uint })
)

;; Map to store accumulated resources for each plot
(define-map plot-resources
  { x: uint, y: uint }
  { accumulated: uint }
)

;; private functions

;; Calculate plot price based on location (proximity to center gives higher value)
(define-private (calculate-plot-price (x uint) (y uint))
  (let
    (
      (center u5000)
      (distance-x (if (>= x center) (- x center) (- center x)))
      (distance-y (if (>= y center) (- y center) (- center y)))
      (distance-from-center (+ distance-x distance-y))
      (base-price (var-get base-plot-price))
      ;; Closer to center = higher price (inverse relationship)
      (location-multiplier (if (<= distance-from-center u100)
                              u500 ;; Very close to center: 5x multiplier
                              (if (<= distance-from-center u500)
                                  u300 ;; Close to center: 3x multiplier
                                  (if (<= distance-from-center u1000)
                                      u200 ;; Moderate distance: 2x multiplier
                                      u100)))) ;; Far from center: 1x multiplier
    )
    (/ (* base-price location-multiplier) u100)
  )
)

;; Determine resource type based on location (different quadrants have different resources)
(define-private (get-resource-type (x uint) (y uint))
  (let
    (
      (center u5000)
      (is-north (>= y center))
      (is-east (>= x center))
    )
    (if is-north
        (if is-east "crystals" "minerals")
        (if is-east "energy" "essence"))
  )
)

;; Calculate resource generation rate based on location
(define-private (calculate-resource-rate (x uint) (y uint))
  (let
    (
      (center u5000)
      (distance-x (if (>= x center) (- x center) (- center x)))
      (distance-y (if (>= y center) (- y center) (- center y)))
      (distance-from-center (+ distance-x distance-y))
      ;; Base rate: 10 resources per block
      ;; Special zones have higher rates
      (base-rate u10)
    )
    ;; Corner plots (far from center) generate more resources
    (if (>= distance-from-center u4000)
        (* base-rate u3) ;; 3x rate for edge plots
        (if (>= distance-from-center u2000)
            (* base-rate u2) ;; 2x rate for outer plots
            base-rate)) ;; 1x rate for center plots
  )
)

;; Calculate advantage multiplier based on location
(define-private (calculate-advantage-multiplier (x uint) (y uint))
  (let
    (
      (center u5000)
      (distance-x (if (>= x center) (- x center) (- center x)))
      (distance-y (if (>= y center) (- y center) (- center y)))
      (distance-from-center (+ distance-x distance-y))
    )
    ;; Center plots have higher strategic advantage
    (if (<= distance-from-center u100)
        u150 ;; 1.5x advantage multiplier
        (if (<= distance-from-center u500)
            u125 ;; 1.25x advantage multiplier
            u100)) ;; 1x advantage multiplier
  )
)

;; public functions

;; Purchase a plot at specified coordinates
(define-public (buy-plot (x uint) (y uint))
  (let
    (
      (plot-price (calculate-plot-price x y))
      (resource-type (get-resource-type x y))
      (resource-rate (calculate-resource-rate x y))
      (advantage-mult (calculate-advantage-multiplier x y))
      (existing-plot (map-get? plots { x: x, y: y }))
    )
    ;; Validate coordinates
    (asserts! (and (<= x max-coordinate) (<= y max-coordinate)) err-invalid-coordinates)

    ;; Check if plot is already owned
    (asserts! (is-none existing-plot) err-already-owned)

    ;; Transfer STX from buyer to contract
    (try! (stx-transfer? plot-price tx-sender (as-contract tx-sender)))

    ;; Store plot data
    (map-set plots
      { x: x, y: y }
      {
        owner: tx-sender,
        purchase-price: plot-price,
        resource-type: resource-type,
        resource-rate: resource-rate,
        advantage-multiplier: advantage-mult,
        last-claimed: stacks-block-height
      }
    )

    ;; Initialize plot resources
    (map-set plot-resources
      { x: x, y: y }
      { accumulated: u0 }
    )

    ;; Update total plots sold
    (var-set total-plots-sold (+ (var-get total-plots-sold) u1))

    (ok {
      price: plot-price,
      resource-type: resource-type,
      resource-rate: resource-rate,
      advantage-multiplier: advantage-mult
    })
  )
)

;; Claim accumulated resources for a plot
(define-public (claim-resources (x uint) (y uint))
  (let
    (
      (plot (unwrap! (map-get? plots { x: x, y: y }) err-not-found))
      (plot-owner (get owner plot))
      (last-claim (get last-claimed plot))
      (resource-rate (get resource-rate plot))
      (blocks-elapsed (- stacks-block-height last-claim))
      (resources-generated (* blocks-elapsed resource-rate))
      (current-accumulated (default-to { accumulated: u0 }
                           (map-get? plot-resources { x: x, y: y })))
      (total-resources (+ (get accumulated current-accumulated) resources-generated))
    )
    ;; Verify caller is the plot owner
    (asserts! (is-eq tx-sender plot-owner) err-not-owner)

    ;; Update last claimed timestamp
    (map-set plots
      { x: x, y: y }
      (merge plot { last-claimed: stacks-block-height })
    )

    ;; Reset accumulated resources
    (map-set plot-resources
      { x: x, y: y }
      { accumulated: u0 }
    )

    (ok total-resources)
  )
)

;; Transfer plot ownership to another user
(define-public (transfer-plot (x uint) (y uint) (new-owner principal))
  (let
    (
      (plot (unwrap! (map-get? plots { x: x, y: y }) err-not-found))
      (current-owner (get owner plot))
    )
    ;; Verify caller is the current owner
    (asserts! (is-eq tx-sender current-owner) err-not-owner)

    ;; Update plot owner
    (map-set plots
      { x: x, y: y }
      (merge plot { owner: new-owner })
    )

    (ok true)
  )
)

;; Owner function to update base plot price
(define-public (set-base-price (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-price u0) err-invalid-price)
    (var-set base-plot-price new-price)
    (ok true)
  )
)

;; Owner function to withdraw contract balance
(define-public (withdraw-funds (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (ok true)
  )
)

;; read only functions

;; Get plot information
(define-read-only (get-plot-info (x uint) (y uint))
  (map-get? plots { x: x, y: y })
)

;; Get accumulated resources for a plot (including pending)
(define-read-only (get-plot-resources (x uint) (y uint))
  (match (map-get? plots { x: x, y: y })
    plot
    (let
      (
        (last-claim (get last-claimed plot))
        (resource-rate (get resource-rate plot))
        (blocks-elapsed (- stacks-block-height last-claim))
        (resources-generated (* blocks-elapsed resource-rate))
        (current-accumulated (default-to { accumulated: u0 }
                             (map-get? plot-resources { x: x, y: y })))
        (total-resources (+ (get accumulated current-accumulated) resources-generated))
      )
      (ok total-resources)
    )
    err-not-found
  )
)

;; Calculate price for a plot before purchase
(define-read-only (get-plot-price (x uint) (y uint))
  (ok (calculate-plot-price x y))
)

;; Get plot attributes without purchasing
(define-read-only (preview-plot (x uint) (y uint))
  (ok {
    price: (calculate-plot-price x y),
    resource-type: (get-resource-type x y),
    resource-rate: (calculate-resource-rate x y),
    advantage-multiplier: (calculate-advantage-multiplier x y)
  })
)

;; Check if a plot is owned
(define-read-only (is-plot-owned (x uint) (y uint))
  (is-some (map-get? plots { x: x, y: y }))
)

;; Get total plots sold
(define-read-only (get-total-plots-sold)
  (ok (var-get total-plots-sold))
)

;; Get base plot price
(define-read-only (get-base-price)
  (ok (var-get base-plot-price))
)

;; Get contract balance
(define-read-only (get-contract-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)
