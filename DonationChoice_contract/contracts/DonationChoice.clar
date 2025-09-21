
;; title: DonationChoice
;; version: 1.0.0
;; summary: A philanthropic democracy platform for charitable fund allocation and impact-driven giving
;; description: This contract enables democratic decision-making for charitable donations,
;;              allowing community members to propose charities, vote on proposals, and
;;              allocate funds transparently.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-VOTED (err u101))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u102))
(define-constant ERR-VOTING-ENDED (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant VOTING-PERIOD u144) ;; ~24 hours in blocks (assuming 10min blocks)

;; Data variables
(define-data-var proposal-counter uint u0)
(define-data-var total-funds uint u0)

;; Data maps
(define-map proposals
  { proposal-id: uint }
  {
    charity-name: (string-ascii 100),
    description: (string-ascii 500),
    target-amount: uint,
    proposer: principal,
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    status: (string-ascii 20) ;; "active", "approved", "rejected", "executed"
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, amount: uint }
)

(define-map member-balances
  { member: principal }
  { balance: uint }
)

(define-map charity-allocations
  { proposal-id: uint }
  { amount-allocated: uint, executed: bool }
)

;; Public functions

;; Allow users to deposit STX to participate in the donation pool
(define-public (deposit (amount uint))
  (let ((current-balance (default-to u0 (get balance (map-get? member-balances { member: tx-sender })))))
    (if (> amount u0)
      (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set member-balances
          { member: tx-sender }
          { balance: (+ current-balance amount) })
        (var-set total-funds (+ (var-get total-funds) amount))
        (ok true))
      ERR-INVALID-AMOUNT)))

;; Propose a new charity for funding
(define-public (propose-charity (charity-name (string-ascii 100))
                               (description (string-ascii 500))
                               (target-amount uint))
  (let ((proposal-id (+ (var-get proposal-counter) u1)))
    (if (and (> target-amount u0)
             (> (len charity-name) u0)
             (> (len description) u0))
      (begin
        (map-set proposals
          { proposal-id: proposal-id }
          {
            charity-name: charity-name,
            description: description,
            target-amount: target-amount,
            proposer: tx-sender,
            votes-for: u0,
            votes-against: u0,
            created-at: block-height,
            status: "active"
          })
        (var-set proposal-counter proposal-id)
        (ok proposal-id))
      ERR-INVALID-AMOUNT)))

;; Vote on a charity proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool) (vote-amount uint))
  (let ((proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
        (member-balance (default-to u0 (get balance (map-get? member-balances { member: tx-sender }))))
        (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender })))
    (asserts! (is-eq (get status proposal) "active") ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (<= (+ (get created-at proposal) VOTING-PERIOD) block-height) ERR-VOTING-ENDED)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
    (asserts! (<= vote-amount member-balance) ERR-INSUFFICIENT-FUNDS)
    (asserts! (> vote-amount u0) ERR-INVALID-AMOUNT)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-for, amount: vote-amount })

    ;; Update proposal vote counts
    (if vote-for
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-for: (+ (get votes-for proposal) vote-amount) }))
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-against: (+ (get votes-against proposal) vote-amount) })))

    (ok true)))

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND)))
    (asserts! (is-eq (get status proposal) "active") ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (>= block-height (+ (get created-at proposal) VOTING-PERIOD)) ERR-VOTING-ENDED)

    (let ((new-status (if (> (get votes-for proposal) (get votes-against proposal))
                        "approved"
                        "rejected")))
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: new-status }))
      (ok new-status))))

;; Execute an approved proposal (allocate funds)
(define-public (execute-proposal (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND)))
    (asserts! (is-eq (get status proposal) "approved") ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (<= (get target-amount proposal) (var-get total-funds)) ERR-INSUFFICIENT-FUNDS)

    ;; Mark as executed
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { status: "executed" }))

    ;; Record allocation
    (map-set charity-allocations
      { proposal-id: proposal-id }
      { amount-allocated: (get target-amount proposal), executed: true })

    ;; Update total funds
    (var-set total-funds (- (var-get total-funds) (get target-amount proposal)))

    (ok true)))

;; Read-only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id }))

;; Get member balance
(define-read-only (get-member-balance (member principal))
  (default-to u0 (get balance (map-get? member-balances { member: member }))))

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter }))

;; Get total funds in the contract
(define-read-only (get-total-funds)
  (var-get total-funds))

;; Get current proposal counter
(define-read-only (get-proposal-counter)
  (var-get proposal-counter))

;; Check if voting period is active for a proposal
(define-read-only (is-voting-active (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (and (is-eq (get status proposal) "active")
                  (< block-height (+ (get created-at proposal) VOTING-PERIOD)))
    false))

;; Get charity allocation details
(define-read-only (get-charity-allocation (proposal-id uint))
  (map-get? charity-allocations { proposal-id: proposal-id }))
