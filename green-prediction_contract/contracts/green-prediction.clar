;; title: green-prediction
;; version: 1.0.0
;; summary: A prediction market for carbon credit prices and climate events
;; description: This contract allows users to create and participate in prediction markets
;;              for future carbon credit prices and climate-related events

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-market-closed (err u103))
(define-constant err-market-resolved (err u104))
(define-constant err-invalid-outcome (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-market-not-resolved (err u108))
(define-constant err-already-claimed (err u109))
(define-constant err-no-position (err u110))
(define-constant err-invalid-deadline (err u111))

;; Market types
(define-constant market-type-carbon-price u1)
(define-constant market-type-climate-event u2)

;; data vars
(define-data-var market-nonce uint u0)

;; data maps
;; Market storage: stores all prediction markets
(define-map markets
  uint
  {
    creator: principal,
    title: (string-ascii 200),
    description: (string-ascii 500),
    market-type: uint,
    deadline: uint,
    resolution-deadline: uint,
    total-yes-stake: uint,
    total-no-stake: uint,
    is-resolved: bool,
    winning-outcome: (optional bool),
    resolver: principal
  }
)

;; User positions: tracks individual user stakes
(define-map positions
  { market-id: uint, user: principal }
  {
    yes-stake: uint,
    no-stake: uint,
    claimed: bool
  }
)

;; Market metadata for carbon price predictions
(define-map carbon-price-data
  uint
  {
    target-price: uint,
    price-decimals: uint,
    carbon-type: (string-ascii 50)
  }
)

;; Market metadata for climate events
(define-map climate-event-data
  uint
  {
    event-type: (string-ascii 100),
    location: (string-ascii 100),
    threshold-value: uint
  }
)

;; public functions

;; Create a new prediction market for carbon credit prices
(define-public (create-carbon-price-market
    (title (string-ascii 200))
    (description (string-ascii 500))
    (deadline uint)
    (resolution-deadline uint)
    (target-price uint)
    (price-decimals uint)
    (carbon-type (string-ascii 50)))
  (let
    (
      (market-id (+ (var-get market-nonce) u1))
    )
    ;; Validate deadlines
    (asserts! (> deadline stacks-block-height) err-invalid-deadline)
    (asserts! (> resolution-deadline deadline) err-invalid-deadline)

    ;; Create market
    (map-set markets market-id
      {
        creator: tx-sender,
        title: title,
        description: description,
        market-type: market-type-carbon-price,
        deadline: deadline,
        resolution-deadline: resolution-deadline,
        total-yes-stake: u0,
        total-no-stake: u0,
        is-resolved: false,
        winning-outcome: none,
        resolver: tx-sender
      }
    )

    ;; Store carbon price specific data
    (map-set carbon-price-data market-id
      {
        target-price: target-price,
        price-decimals: price-decimals,
        carbon-type: carbon-type
      }
    )

    ;; Increment nonce
    (var-set market-nonce market-id)
    (ok market-id)
  )
)

;; Create a new prediction market for climate events
(define-public (create-climate-event-market
    (title (string-ascii 200))
    (description (string-ascii 500))
    (deadline uint)
    (resolution-deadline uint)
    (event-type (string-ascii 100))
    (location (string-ascii 100))
    (threshold-value uint))
  (let
    (
      (market-id (+ (var-get market-nonce) u1))
    )
    ;; Validate deadlines
    (asserts! (> deadline stacks-block-height) err-invalid-deadline)
    (asserts! (> resolution-deadline deadline) err-invalid-deadline)

    ;; Create market
    (map-set markets market-id
      {
        creator: tx-sender,
        title: title,
        description: description,
        market-type: market-type-climate-event,
        deadline: deadline,
        resolution-deadline: resolution-deadline,
        total-yes-stake: u0,
        total-no-stake: u0,
        is-resolved: false,
        winning-outcome: none,
        resolver: tx-sender
      }
    )

    ;; Store climate event specific data
    (map-set climate-event-data market-id
      {
        event-type: event-type,
        location: location,
        threshold-value: threshold-value
      }
    )

    ;; Increment nonce
    (var-set market-nonce market-id)
    (ok market-id)
  )
)

;; Place a bet on a market outcome
(define-public (place-bet (market-id uint) (outcome bool) (amount uint))
  (let
    (
      (market (unwrap! (map-get? markets market-id) err-not-found))
      (current-position (default-to
        { yes-stake: u0, no-stake: u0, claimed: false }
        (map-get? positions { market-id: market-id, user: tx-sender })
      ))
    )
    ;; Validate market is open
    (asserts! (<= stacks-block-height (get deadline market)) err-market-closed)
    (asserts! (is-eq (get is-resolved market) false) err-market-resolved)
    (asserts! (> amount u0) err-insufficient-funds)

    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update position
    (if outcome
      ;; Betting YES
      (begin
        (map-set positions { market-id: market-id, user: tx-sender }
          (merge current-position { yes-stake: (+ (get yes-stake current-position) amount) })
        )
        (map-set markets market-id
          (merge market { total-yes-stake: (+ (get total-yes-stake market) amount) })
        )
      )
      ;; Betting NO
      (begin
        (map-set positions { market-id: market-id, user: tx-sender }
          (merge current-position { no-stake: (+ (get no-stake current-position) amount) })
        )
        (map-set markets market-id
          (merge market { total-no-stake: (+ (get total-no-stake market) amount) })
        )
      )
    )
    (ok true)
  )
)

;; Resolve a market (only creator/resolver can call)
(define-public (resolve-market (market-id uint) (outcome bool))
  (let
    (
      (market (unwrap! (map-get? markets market-id) err-not-found))
    )
    ;; Validate caller is resolver
    (asserts! (is-eq tx-sender (get resolver market)) err-unauthorized)
    ;; Validate market deadline has passed
    (asserts! (> stacks-block-height (get deadline market)) err-market-closed)
    ;; Validate market not already resolved
    (asserts! (is-eq (get is-resolved market) false) err-market-resolved)

    ;; Update market with resolution
    (map-set markets market-id
      (merge market
        {
          is-resolved: true,
          winning-outcome: (some outcome)
        }
      )
    )
    (ok true)
  )
)

;; Claim winnings from a resolved market
(define-public (claim-winnings (market-id uint))
  (let
    (
      (market (unwrap! (map-get? markets market-id) err-not-found))
      (position (unwrap! (map-get? positions { market-id: market-id, user: tx-sender }) err-no-position))
      (winning-outcome (unwrap! (get winning-outcome market) err-market-not-resolved))
    )
    ;; Validate market is resolved
    (asserts! (get is-resolved market) err-market-not-resolved)
    ;; Validate user hasn't claimed yet
    (asserts! (is-eq (get claimed position) false) err-already-claimed)

    (let
      (
        (user-winning-stake (if winning-outcome (get yes-stake position) (get no-stake position)))
        (total-winning-stake (if winning-outcome (get total-yes-stake market) (get total-no-stake market)))
        (total-losing-stake (if winning-outcome (get total-no-stake market) (get total-yes-stake market)))
        (payout (calculate-payout user-winning-stake total-winning-stake total-losing-stake))
      )
      ;; Validate user has winning position
      (asserts! (> user-winning-stake u0) err-no-position)

      ;; Mark as claimed
      (map-set positions { market-id: market-id, user: tx-sender }
        (merge position { claimed: true })
      )

      ;; Transfer winnings
      (try! (as-contract (stx-transfer? payout tx-sender tx-sender)))
      (ok payout)
    )
  )
)

;; read only functions

;; Get market details
(define-read-only (get-market (market-id uint))
  (ok (map-get? markets market-id))
)

;; Get carbon price market data
(define-read-only (get-carbon-price-data (market-id uint))
  (ok (map-get? carbon-price-data market-id))
)

;; Get climate event market data
(define-read-only (get-climate-event-data (market-id uint))
  (ok (map-get? climate-event-data market-id))
)

;; Get user position in a market
(define-read-only (get-position (market-id uint) (user principal))
  (ok (map-get? positions { market-id: market-id, user: user }))
)

;; Get current market nonce
(define-read-only (get-market-nonce)
  (ok (var-get market-nonce))
)

;; Calculate potential winnings for a user
(define-read-only (get-potential-winnings (market-id uint) (user principal) (assumed-outcome bool))
  (let
    (
      (market (unwrap! (map-get? markets market-id) err-not-found))
      (position (unwrap! (map-get? positions { market-id: market-id, user: user }) err-no-position))
    )
    (let
      (
        (user-winning-stake (if assumed-outcome (get yes-stake position) (get no-stake position)))
        (total-winning-stake (if assumed-outcome (get total-yes-stake market) (get total-no-stake market)))
        (total-losing-stake (if assumed-outcome (get total-no-stake market) (get total-yes-stake market)))
      )
      (ok (calculate-payout user-winning-stake total-winning-stake total-losing-stake))
    )
  )
)

;; private functions

;; Calculate payout based on proportional share
(define-private (calculate-payout (user-stake uint) (total-winning-stake uint) (total-losing-stake uint))
  (if (is-eq total-winning-stake u0)
    u0
    (+ user-stake (/ (* user-stake total-losing-stake) total-winning-stake))
  )
)
