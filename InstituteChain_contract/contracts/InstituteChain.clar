;; title: InstituteChain
;; version: 1.0.0
;; summary: Academic rule-making protocol with implementation framework
;; description: A decentralized governance system for academic institutions to propose,
;; vote on, and implement academic rules and policies in a transparent and democratic manner.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-proposal (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-voting-ended (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-insufficient-votes (err u107))
(define-constant err-already-executed (err u108))
(define-constant err-not-member (err u109))
(define-constant err-already-member (err u110))

;; Voting configuration
(define-constant voting-period u1440) ;; blocks (~10 days assuming 10-min blocks)
(define-constant min-quorum u3) ;; minimum votes required for proposal to pass

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var rule-count uint u0)
(define-data-var member-count uint u0)

;; data maps
;;

;; Academic institution members (faculty, administrators, etc.)
(define-map members
    principal
    {
        joined-at: uint,
        voting-power: uint,
        is-active: bool
    }
)

;; Rule proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        created-at: uint,
        voting-ends-at: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        passed: bool
    }
)

;; Track who voted on which proposal
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, voted-at: uint}
)

;; Implemented academic rules
(define-map rules
    uint
    {
        proposal-id: uint,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        implemented-at: uint,
        implemented-by: principal,
        is-active: bool
    }
)

;; public functions
;;

;; Register as a member of the academic institution
(define-public (register-member)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? members caller)) err-already-member)
        (map-set members caller {
            joined-at: stacks-block-height,
            voting-power: u1,
            is-active: true
        })
        (var-set member-count (+ (var-get member-count) u1))
        (ok true)
    )
)

;; Update member voting power (admin only)
(define-public (update-voting-power (member principal) (new-power uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? members member)) err-not-member)
        (match (map-get? members member)
            member-data
            (begin
                (map-set members member (merge member-data {voting-power: new-power}))
                (ok true)
            )
            err-not-member
        )
    )
)

;; Deactivate a member (admin only)
(define-public (deactivate-member (member principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? members member)) err-not-member)
        (match (map-get? members member)
            member-data
            (begin
                (map-set members member (merge member-data {is-active: false}))
                (ok true)
            )
            err-not-member
        )
    )
)

;; Create a new rule proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
)
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (caller tx-sender)
        )
        (asserts! (is-member-active caller) err-not-member)
        (map-set proposals proposal-id {
            proposer: caller,
            title: title,
            description: description,
            category: category,
            created-at: stacks-block-height,
            voting-ends-at: (+ stacks-block-height voting-period),
            votes-for: u0,
            votes-against: u0,
            executed: false,
            passed: false
        })
        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (member-data (unwrap! (map-get? members caller) err-not-member))
            (voting-power (get voting-power member-data))
        )
        ;; Validations
        (asserts! (get is-active member-data) err-not-authorized)
        (asserts! (< stacks-block-height (get voting-ends-at proposal)) err-voting-ended)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: caller})) err-already-voted)

        ;; Record vote
        (map-set votes {proposal-id: proposal-id, voter: caller} {
            vote: vote-for,
            voted-at: stacks-block-height
        })

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (if vote-for
                (merge proposal {votes-for: (+ (get votes-for proposal) voting-power)})
                (merge proposal {votes-against: (+ (get votes-against proposal) voting-power)})
            )
        )
        (ok true)
    )
)

;; Execute a proposal (implement the rule if it passed)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        )
        ;; Validations
        (asserts! (is-member-active caller) err-not-member)
        (asserts! (>= stacks-block-height (get voting-ends-at proposal)) err-voting-active)
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (>= total-votes min-quorum) err-insufficient-votes)

        (let
            (
                (passed (> (get votes-for proposal) (get votes-against proposal)))
            )
            ;; Mark proposal as executed
            (map-set proposals proposal-id (merge proposal {
                executed: true,
                passed: passed
            }))

            ;; If passed, create a new rule
            (if passed
                (let
                    (
                        (rule-id (+ (var-get rule-count) u1))
                    )
                    (map-set rules rule-id {
                        proposal-id: proposal-id,
                        title: (get title proposal),
                        description: (get description proposal),
                        category: (get category proposal),
                        implemented-at: stacks-block-height,
                        implemented-by: caller,
                        is-active: true
                    })
                    (var-set rule-count rule-id)
                    (ok {executed: true, passed: true, rule-id: (some rule-id)})
                )
                (ok {executed: true, passed: false, rule-id: none})
            )
        )
    )
)

;; Deactivate a rule (admin only)
(define-public (deactivate-rule (rule-id uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (match (map-get? rules rule-id)
            rule-data
            (begin
                (map-set rules rule-id (merge rule-data {is-active: false}))
                (ok true)
            )
            err-invalid-proposal
        )
    )
)

;; read only functions
;;

;; Check if an address is an active member
(define-read-only (is-member-active (address principal))
    (match (map-get? members address)
        member-data (get is-active member-data)
        false
    )
)

;; Get member details
(define-read-only (get-member (address principal))
    (ok (map-get? members address))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get voting status for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get rule details
(define-read-only (get-rule (rule-id uint))
    (ok (map-get? rules rule-id))
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get total number of rules
(define-read-only (get-rule-count)
    (ok (var-get rule-count))
)

;; Get total number of members
(define-read-only (get-member-count)
    (ok (var-get member-count))
)

;; Check if proposal voting is still active
(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (< stacks-block-height (get voting-ends-at proposal)))
        err-proposal-not-found
    )
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
            executed: (get executed proposal),
            passed: (get passed proposal)
        })
        err-proposal-not-found
    )
)

;; private functions
;;
