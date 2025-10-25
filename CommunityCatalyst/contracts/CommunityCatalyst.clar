;; CommunityCatalyst - Decentralized Community Funding Protocol
;; A quadratic funding mechanism for community initiatives on Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-round-not-active (err u104))
(define-constant err-round-ended (err u105))
(define-constant err-already-contributed (err u106))
(define-constant err-unauthorized (err u107))

;; Data Variables
(define-data-var round-counter uint u0)
(define-data-var platform-fee-basis-points uint u200) ;; 2% (in basis points)

;; Data Maps
(define-map funding-rounds
  uint
  {
    round-name: (string-ascii 50),
    round-details: (string-ascii 500),
    organizer: principal,
    matching-pool: uint,
    total-contributions: uint,
    launched-at: uint,
    expires-at: uint,
    is-active: bool,
    is-finalized: bool
  }
)

(define-map initiatives
  { round-id: uint, initiative-id: uint }
  {
    creator: principal,
    initiative-name: (string-ascii 50),
    initiative-details: (string-ascii 500),
    funds-raised: uint,
    contributor-count: uint,
    is-active: bool
  }
)

(define-map initiative-counter
  uint
  uint
)

(define-map contribution-records
  { round-id: uint, initiative-id: uint, contributor: principal }
  {
    contribution-amount: uint,
    contributed-at: uint
  }
)

(define-map initiative-contributors
  { round-id: uint, initiative-id: uint }
  (list 1000 principal)
)

;; Read-only functions
(define-read-only (get-funding-round (round-id uint))
  (map-get? funding-rounds round-id)
)

(define-read-only (get-initiative (round-id uint) (initiative-id uint))
  (map-get? initiatives { round-id: round-id, initiative-id: initiative-id })
)

(define-read-only (get-contribution-record (round-id uint) (initiative-id uint) (contributor principal))
  (map-get? contribution-records { round-id: round-id, initiative-id: initiative-id, contributor: contributor })
)

(define-read-only (get-round-counter)
  (var-get round-counter)
)

(define-read-only (get-initiative-count (round-id uint))
  (default-to u0 (map-get? initiative-counter round-id))
)

;; Helper function for square root using lookup table approach
;; This calculates sqrt for common contributor count values
(define-read-only (compute-sqrt (n uint))
  (if (<= n u1)
    n
    (if (<= n u4)
      u2
      (if (<= n u9)
        u3
        (if (<= n u16)
          u4
          (if (<= n u25)
            u5
            (if (<= n u36)
              u6
              (if (<= n u49)
                u7
                (if (<= n u64)
                  u8
                  (if (<= n u81)
                    u9
                    (if (<= n u100)
                      u10
                      (if (<= n u144)
                        u12
                        (if (<= n u196)
                          u14
                          (if (<= n u256)
                            u16
                            (if (<= n u400)
                              u20
                              (if (<= n u625)
                                u25
                                (if (<= n u900)
                                  u30
                                  (if (<= n u1600)
                                    u40
                                    (if (<= n u2500)
                                      u50
                                      (if (<= n u10000)
                                        u100
                                        (if (<= n u40000)
                                          u200
                                          (if (<= n u90000)
                                            u300
                                            (if (<= n u160000)
                                              u400
                                              (if (<= n u1000000)
                                                u1000
                                                u1000
                                              )
                                            )
                                          )
                                        )
                                      )
                                    )
                                  )
                                )
                              )
                            )
                          )
                        )
                      )
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Calculate matching bonus for an initiative using quadratic formula
(define-read-only (calculate-matching-bonus (round-id uint) (initiative-id uint))
  (let
    (
      (round-info (unwrap! (get-funding-round round-id) u0))
      (initiative-info (unwrap! (get-initiative round-id initiative-id) u0))
      (available-match (get matching-pool round-info))
      (num-contributors (get contributor-count initiative-info))
    )
    ;; Quadratic funding formula: sqrt(contributor-count) * base-amount
    ;; In production, calculate sum of sqrt of individual contributions
    (if (> num-contributors u0)
      (* (compute-sqrt num-contributors) u1000000) ;; 1 STX per sqrt of contributors
      u0
    )
  )
)

;; Public functions

;; Initialize a new funding round
(define-public (create-round 
  (round-name (string-ascii 50))
  (round-details (string-ascii 500))
  (duration-blocks uint))
  (let
    (
      (new-round-id (+ (var-get round-counter) u1))
      (launched-at stacks-block-height)
      (expires-at (+ stacks-block-height duration-blocks))
    )
    (map-set funding-rounds new-round-id {
      round-name: round-name,
      round-details: round-details,
      organizer: tx-sender,
      matching-pool: u0,
      total-contributions: u0,
      launched-at: launched-at,
      expires-at: expires-at,
      is-active: true,
      is-finalized: false
    })
    (var-set round-counter new-round-id)
    (map-set initiative-counter new-round-id u0)
    (ok new-round-id)
  )
)

;; Contribute to matching pool
(define-public (fund-matching-pool (round-id uint) (amount uint))
  (let
    (
      (round-info (unwrap! (get-funding-round round-id) err-not-found))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set funding-rounds round-id
      (merge round-info { matching-pool: (+ (get matching-pool round-info) amount) })
    )
    (ok true)
  )
)

;; Add an initiative to a funding round
(define-public (submit-initiative
  (round-id uint)
  (initiative-name (string-ascii 50))
  (initiative-details (string-ascii 500)))
  (let
    (
      (round-info (unwrap! (get-funding-round round-id) err-not-found))
      (current-initiative-count (get-initiative-count round-id))
      (new-initiative-id (+ current-initiative-count u1))
    )
    (asserts! (get is-active round-info) err-round-not-active)
    (asserts! (< stacks-block-height (get expires-at round-info)) err-round-ended)
    
    (map-set initiatives 
      { round-id: round-id, initiative-id: new-initiative-id }
      {
        creator: tx-sender,
        initiative-name: initiative-name,
        initiative-details: initiative-details,
        funds-raised: u0,
        contributor-count: u0,
        is-active: true
      }
    )
    (map-set initiative-counter round-id new-initiative-id)
    (ok new-initiative-id)
  )
)

;; Make contribution to an initiative
(define-public (contribute (round-id uint) (initiative-id uint) (amount uint))
  (let
    (
      (round-info (unwrap! (get-funding-round round-id) err-not-found))
      (initiative-info (unwrap! (get-initiative round-id initiative-id) err-not-found))
      (existing-contribution (get-contribution-record round-id initiative-id tx-sender))
    )
    (asserts! (get is-active round-info) err-round-not-active)
    (asserts! (>= stacks-block-height (get launched-at round-info)) err-round-not-active)
    (asserts! (< stacks-block-height (get expires-at round-info)) err-round-ended)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-none existing-contribution) err-already-contributed)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record contribution
    (map-set contribution-records
      { round-id: round-id, initiative-id: initiative-id, contributor: tx-sender }
      { contribution-amount: amount, contributed-at: stacks-block-height }
    )
    
    ;; Update initiative stats
    (map-set initiatives
      { round-id: round-id, initiative-id: initiative-id }
      (merge initiative-info {
        funds-raised: (+ (get funds-raised initiative-info) amount),
        contributor-count: (+ (get contributor-count initiative-info) u1)
      })
    )
    
    ;; Update round stats
    (map-set funding-rounds round-id
      (merge round-info {
        total-contributions: (+ (get total-contributions round-info) amount)
      })
    )
    
    (ok true)
  )
)

;; Finalize funding round and enable withdrawals
(define-public (finalize-round (round-id uint))
  (let
    (
      (round-info (unwrap! (get-funding-round round-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get organizer round-info)) err-unauthorized)
    (asserts! (>= stacks-block-height (get expires-at round-info)) err-round-not-active)
    (asserts! (not (get is-finalized round-info)) err-already-exists)
    
    (map-set funding-rounds round-id
      (merge round-info { is-finalized: true, is-active: false })
    )
    (ok true)
  )
)

;; Withdraw funds (for initiative creators after round finalizes)
(define-public (withdraw-funds (round-id uint) (initiative-id uint))
  (let
    (
      (round-info (unwrap! (get-funding-round round-id) err-not-found))
      (initiative-info (unwrap! (get-initiative round-id initiative-id) err-not-found))
      (matching-bonus (calculate-matching-bonus round-id initiative-id))
      (total-payout (+ (get funds-raised initiative-info) matching-bonus))
    )
    (asserts! (is-eq tx-sender (get creator initiative-info)) err-unauthorized)
    (asserts! (get is-finalized round-info) err-round-not-active)
    
    ;; Transfer funds from contract to initiative creator
    (try! (as-contract (stx-transfer? total-payout tx-sender (get creator initiative-info))))
    
    ;; Mark initiative as inactive
    (map-set initiatives
      { round-id: round-id, initiative-id: initiative-id }
      (merge initiative-info { is-active: false })
    )
    
    (ok total-payout)
  )
)

;; Admin function to adjust platform fee
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-basis-points new-fee)
    (ok true)
  )
)