;; title: reverse-auction
;; version: 1.0
;; summary: A reverse auction where the winner is whoever bids the lowest non-duplicate amount
;; description: Users submit bids, and the winner is determined by the lowest unique bid amount

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-auction-not-active (err u101))
(define-constant err-auction-not-ended (err u102))
(define-constant err-already-bid (err u103))
(define-constant err-no-winner (err u104))
(define-constant err-bid-too-low (err u105))

;; data vars
(define-data-var auction-active bool false)
(define-data-var auction-ended bool false)
(define-data-var min-bid uint u1)

;; data maps
;; Track all bids by user
(define-map user-bids principal uint)

;; Track how many times each bid amount has been placed
(define-map bid-counts uint uint)

;; Track all bidders for a given bid amount
(define-map bid-to-users uint (list 100 principal))

;; public functions

;; Start a new auction (owner only)
(define-public (start-auction (minimum-bid uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set auction-active true)
    (var-set auction-ended false)
    (var-set min-bid minimum-bid)
    (ok true)
  )
)

;; Place a bid
(define-public (place-bid (amount uint))
  (let
    (
      (current-count (default-to u0 (map-get? bid-counts amount)))
      (current-bidders (default-to (list) (map-get? bid-to-users amount)))
    )
    (asserts! (var-get auction-active) err-auction-not-active)
    (asserts! (not (var-get auction-ended)) err-auction-not-active)
    (asserts! (is-none (map-get? user-bids tx-sender)) err-already-bid)
    (asserts! (>= amount (var-get min-bid)) err-bid-too-low)

    ;; Record the user's bid
    (map-set user-bids tx-sender amount)

    ;; Increment the count for this bid amount
    (map-set bid-counts amount (+ current-count u1))

    ;; Add user to the list of bidders for this amount
    (map-set bid-to-users amount (unwrap-panic (as-max-len? (append current-bidders tx-sender) u100)))

    (ok true)
  )
)

;; End the auction (owner only)
(define-public (end-auction)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (var-get auction-active) err-auction-not-active)
    (var-set auction-ended true)
    (var-set auction-active false)
    (ok true)
  )
)

;; read only functions

;; Get the bid amount for a specific user
(define-read-only (get-user-bid (user principal))
  (map-get? user-bids user)
)

;; Get the count of bids for a specific amount
(define-read-only (get-bid-count (amount uint))
  (default-to u0 (map-get? bid-counts amount))
)

;; Check if a bid amount is unique (count = 1)
(define-read-only (is-bid-unique (amount uint))
  (is-eq (get-bid-count amount) u1)
)

;; Check auction status
(define-read-only (is-auction-active)
  (var-get auction-active)
)

(define-read-only (is-auction-ended)
  (var-get auction-ended)
)

(define-read-only (get-min-bid)
  (var-get min-bid)
)

;; Get all bidders for a specific amount
(define-read-only (get-bidders-for-amount (amount uint))
  (map-get? bid-to-users amount)
)
