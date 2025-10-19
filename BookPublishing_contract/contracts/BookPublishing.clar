;; title: BookPublishing
;; version: 1.0.0
;; summary: Multi-signature wallet for publishing advances
;; description: A smart contract that manages publishing advances requiring approval from both author and publisher

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-advance (err u102))
(define-constant err-already-approved (err u103))
(define-constant err-already-rejected (err u104))
(define-constant err-not-approved (err u105))
(define-constant err-already-executed (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-transfer-failed (err u108))
(define-constant err-invalid-amount (err u109))

;; Data Variables
(define-data-var advance-nonce uint u0)

;; Data Maps
;; Tracks publishing advances with their details
(define-map advances
  uint
  {
    author: principal,
    publisher: principal,
    amount: uint,
    description: (string-ascii 256),
    author-approved: bool,
    publisher-approved: bool,
    executed: bool,
    rejected: bool,
    created-at: uint
  }
)

;; Tracks registered authors and publishers
(define-map registered-authors principal bool)
(define-map registered-publishers principal bool)

;; Public Functions

;; Register an author
(define-public (register-author (author principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set registered-authors author true))
  )
)

;; Register a publisher
(define-public (register-publisher (publisher principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set registered-publishers publisher true))
  )
)

;; Create a new publishing advance request
(define-public (create-advance (author principal) (publisher principal) (amount uint) (description (string-ascii 256)))
  (let
    (
      (advance-id (var-get advance-nonce))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-registered-author author) err-not-authorized)
    (asserts! (is-registered-publisher publisher) err-not-authorized)

    (map-set advances advance-id
      {
        author: author,
        publisher: publisher,
        amount: amount,
        description: description,
        author-approved: false,
        publisher-approved: false,
        executed: false,
        rejected: false,
        created-at: block-height
      }
    )

    (var-set advance-nonce (+ advance-id u1))
    (ok advance-id)
  )
)

;; Author approves the advance
(define-public (author-approve (advance-id uint))
  (let
    (
      (advance (unwrap! (map-get? advances advance-id) err-invalid-advance))
    )
    (asserts! (is-eq tx-sender (get author advance)) err-not-authorized)
    (asserts! (not (get executed advance)) err-already-executed)
    (asserts! (not (get rejected advance)) err-already-rejected)
    (asserts! (not (get author-approved advance)) err-already-approved)

    (ok (map-set advances advance-id
      (merge advance { author-approved: true })
    ))
  )
)

;; Publisher approves the advance
(define-public (publisher-approve (advance-id uint))
  (let
    (
      (advance (unwrap! (map-get? advances advance-id) err-invalid-advance))
    )
    (asserts! (is-eq tx-sender (get publisher advance)) err-not-authorized)
    (asserts! (not (get executed advance)) err-already-executed)
    (asserts! (not (get rejected advance)) err-already-rejected)
    (asserts! (not (get publisher-approved advance)) err-already-approved)

    (ok (map-set advances advance-id
      (merge advance { publisher-approved: true })
    ))
  )
)

;; Reject an advance (can be done by either author or publisher)
(define-public (reject-advance (advance-id uint))
  (let
    (
      (advance (unwrap! (map-get? advances advance-id) err-invalid-advance))
    )
    (asserts!
      (or
        (is-eq tx-sender (get author advance))
        (is-eq tx-sender (get publisher advance))
      )
      err-not-authorized
    )
    (asserts! (not (get executed advance)) err-already-executed)
    (asserts! (not (get rejected advance)) err-already-rejected)

    (ok (map-set advances advance-id
      (merge advance { rejected: true })
    ))
  )
)

;; Execute the advance payment (transfers funds to author)
(define-public (execute-advance (advance-id uint))
  (let
    (
      (advance (unwrap! (map-get? advances advance-id) err-invalid-advance))
      (amount (get amount advance))
      (author (get author advance))
    )
    (asserts! (not (get executed advance)) err-already-executed)
    (asserts! (not (get rejected advance)) err-already-rejected)
    (asserts! (get author-approved advance) err-not-approved)
    (asserts! (get publisher-approved advance) err-not-approved)
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) amount) err-insufficient-balance)

    ;; Transfer STX from contract to author
    (try! (as-contract (stx-transfer? amount tx-sender author)))

    ;; Mark as executed
    (map-set advances advance-id
      (merge advance { executed: true })
    )

    (ok true)
  )
)

;; Deposit STX into the contract
(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (ok true)
  )
)

;; Withdraw STX from the contract (owner only)
(define-public (withdraw (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) amount) err-insufficient-balance)

    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (ok true)
  )
)

;; Read-Only Functions

;; Get advance details
(define-read-only (get-advance (advance-id uint))
  (map-get? advances advance-id)
)

;; Check if an author is registered
(define-read-only (is-registered-author (author principal))
  (default-to false (map-get? registered-authors author))
)

;; Check if a publisher is registered
(define-read-only (is-registered-publisher (publisher principal))
  (default-to false (map-get? registered-publishers publisher))
)

;; Get current advance nonce
(define-read-only (get-advance-nonce)
  (var-get advance-nonce)
)

;; Get contract balance
(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)

;; Check if advance is fully approved
(define-read-only (is-advance-approved (advance-id uint))
  (match (map-get? advances advance-id)
    advance (and (get author-approved advance) (get publisher-approved advance))
    false
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  contract-owner
)
