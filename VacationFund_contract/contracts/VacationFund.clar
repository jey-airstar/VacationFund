;; title: VacationFund
;; version: 1.0.0
;; summary: Multi-signature wallet smart contract for family vacation savings requiring spouse consensus
;; description: This contract allows two spouses to manage a shared vacation fund where both must approve withdrawals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-spouse (err u101))
(define-constant err-already-initialized (err u102))
(define-constant err-not-initialized (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-already-approved (err u105))
(define-constant err-proposal-not-found (err u106))
(define-constant err-proposal-expired (err u107))
(define-constant err-proposal-already-executed (err u108))
(define-constant err-invalid-amount (err u109))

;; Data variables
(define-data-var spouse1 (optional principal) none)
(define-data-var spouse2 (optional principal) none)
(define-data-var initialized bool false)
(define-data-var proposal-nonce uint u0)

;; Data maps
(define-map withdrawal-proposals
  uint
  {
    proposer: principal,
    recipient: principal,
    amount: uint,
    reason: (string-ascii 256),
    spouse1-approved: bool,
    spouse2-approved: bool,
    executed: bool,
    created-at: uint,
    expires-at: uint
  }
)

;; Private functions

(define-private (is-spouse (sender principal))
  (let
    (
      (s1 (var-get spouse1))
      (s2 (var-get spouse2))
    )
    (or
      (is-eq (some sender) s1)
      (is-eq (some sender) s2)
    )
  )
)

(define-private (get-spouse-number (sender principal))
  (let
    (
      (s1 (var-get spouse1))
      (s2 (var-get spouse2))
    )
    (if (is-eq (some sender) s1)
      u1
      (if (is-eq (some sender) s2)
        u2
        u0
      )
    )
  )
)

;; Read-only functions

(define-read-only (get-spouses)
  {
    spouse1: (var-get spouse1),
    spouse2: (var-get spouse2)
  }
)

(define-read-only (get-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (is-initialized)
  (var-get initialized)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? withdrawal-proposals proposal-id)
)

(define-read-only (get-current-proposal-nonce)
  (var-get proposal-nonce)
)

(define-read-only (is-proposal-approved (proposal-id uint))
  (match (map-get? withdrawal-proposals proposal-id)
    proposal
      (and
        (get spouse1-approved proposal)
        (get spouse2-approved proposal)
      )
    false
  )
)

;; Public functions

;; Initialize the contract with two spouses
(define-public (initialize (s1 principal) (s2 principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get initialized)) err-already-initialized)
    (var-set spouse1 (some s1))
    (var-set spouse2 (some s2))
    (var-set initialized true)
    (ok true)
  )
)

;; Deposit STX into the vacation fund
(define-public (deposit (amount uint))
  (begin
    (asserts! (var-get initialized) err-not-initialized)
    (asserts! (is-spouse tx-sender) err-not-spouse)
    (asserts! (> amount u0) err-invalid-amount)
    (stx-transfer? amount tx-sender (as-contract tx-sender))
  )
)

;; Create a withdrawal proposal
(define-public (propose-withdrawal (recipient principal) (amount uint) (reason (string-ascii 256)))
  (let
    (
      (proposal-id (var-get proposal-nonce))
      (spouse-num (get-spouse-number tx-sender))
      (current-block block-height)
      (expiry-block (+ current-block u1440)) ;; ~10 days (assuming 10 min blocks)
    )
    (asserts! (var-get initialized) err-not-initialized)
    (asserts! (is-spouse tx-sender) err-not-spouse)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (get-balance)) err-insufficient-balance)

    (map-set withdrawal-proposals proposal-id
      {
        proposer: tx-sender,
        recipient: recipient,
        amount: amount,
        reason: reason,
        spouse1-approved: (is-eq spouse-num u1),
        spouse2-approved: (is-eq spouse-num u2),
        executed: false,
        created-at: current-block,
        expires-at: expiry-block
      }
    )
    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Approve a withdrawal proposal
(define-public (approve-withdrawal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? withdrawal-proposals proposal-id) err-proposal-not-found))
      (spouse-num (get-spouse-number tx-sender))
    )
    (asserts! (var-get initialized) err-not-initialized)
    (asserts! (is-spouse tx-sender) err-not-spouse)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)
    (asserts! (<= block-height (get expires-at proposal)) err-proposal-expired)

    ;; Check if spouse already approved
    (asserts!
      (if (is-eq spouse-num u1)
        (not (get spouse1-approved proposal))
        (if (is-eq spouse-num u2)
          (not (get spouse2-approved proposal))
          false
        )
      )
      err-already-approved
    )

    ;; Update approval status
    (map-set withdrawal-proposals proposal-id
      (merge proposal
        {
          spouse1-approved: (if (is-eq spouse-num u1) true (get spouse1-approved proposal)),
          spouse2-approved: (if (is-eq spouse-num u2) true (get spouse2-approved proposal))
        }
      )
    )
    (ok true)
  )
)

;; Execute a withdrawal proposal if both spouses approved
(define-public (execute-withdrawal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? withdrawal-proposals proposal-id) err-proposal-not-found))
    )
    (asserts! (var-get initialized) err-not-initialized)
    (asserts! (is-spouse tx-sender) err-not-spouse)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)
    (asserts! (<= block-height (get expires-at proposal)) err-proposal-expired)
    (asserts! (get spouse1-approved proposal) err-not-spouse)
    (asserts! (get spouse2-approved proposal) err-not-spouse)

    ;; Mark as executed
    (map-set withdrawal-proposals proposal-id
      (merge proposal { executed: true })
    )

    ;; Transfer funds
    (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal)))
  )
)
