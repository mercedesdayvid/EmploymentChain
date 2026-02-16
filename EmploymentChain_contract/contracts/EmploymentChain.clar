;; title: EmploymentChain
;; version: 1.0.0
;; summary: Employment governance contract for company regulation-making and personnel handbook voting
;; description: Features participation incentives and transparent policy update mechanics

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-proposal-not-found (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-voting-closed (err u104))
(define-constant err-invalid-proposal (err u105))
(define-constant err-policy-not-found (err u106))
(define-constant err-insufficient-participation (err u107))
(define-constant err-already-employee (err u108))
(define-constant err-not-employee (err u109))

;; Proposal types
(define-constant proposal-type-regulation u1)
(define-constant proposal-type-handbook u2)
(define-constant proposal-type-policy u3)

;; Voting parameters
(define-constant voting-period u144) ;; ~1 day in blocks (assuming 10 min blocks)
(define-constant min-participation-percentage u30) ;; 30% minimum participation
(define-constant participation-reward u100) ;; Reward for voting (in points)

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var policy-counter uint u0)
(define-data-var total-employees uint u0)
(define-data-var company-name (string-ascii 100) "")

;; Data Maps

;; Employee registry
(define-map employees
    principal
    {
        active: bool,
        role: (string-ascii 50),
        participation-points: uint,
        joined-at: uint
    }
)

;; Proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 200),
        description: (string-utf8 1000),
        proposal-type: uint,
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        passed: bool,
        total-voters: uint
    }
)

;; Vote tracking
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, voted-at: uint}
)

;; Company policies/regulations
(define-map policies
    uint
    {
        title: (string-ascii 200),
        content: (string-utf8 2000),
        policy-type: uint,
        created-by: principal,
        created-at: uint,
        updated-at: uint,
        active: bool,
        proposal-id: uint
    }
)

;; Policy version history
(define-map policy-history
    {policy-id: uint, version: uint}
    {
        content: (string-utf8 2000),
        updated-by: principal,
        updated-at: uint
    }
)

;; Read-Only Functions

(define-read-only (get-employee (employee principal))
    (map-get? employees employee)
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-policy (policy-id uint))
    (map-get? policies policy-id)
)

(define-read-only (get-policy-version (policy-id uint) (version uint))
    (map-get? policy-history {policy-id: policy-id, version: version})
)

(define-read-only (get-total-employees)
    (ok (var-get total-employees))
)

(define-read-only (get-company-name)
    (ok (var-get company-name))
)

(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (let
                (
                    (current-block stacks-block-height)
                )
                (ok (and
                    (>= current-block (get start-block proposal))
                    (<= current-block (get end-block proposal))
                    (not (get executed proposal))
                ))
            )
        (err err-proposal-not-found)
    )
)

(define-read-only (get-participation-rate (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (let
                (
                    (total-emps (var-get total-employees))
                    (voters (get total-voters proposal))
                )
                (if (> total-emps u0)
                    (ok (/ (* voters u100) total-emps))
                    (ok u0)
                )
            )
        (err err-proposal-not-found)
    )
)

;; Private Functions

(define-private (is-employee (user principal))
    (match (map-get? employees user)
        employee (get active employee)
        false
    )
)

(define-private (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

(define-private (calculate-result (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (let
                (
                    (votes-for (get votes-for proposal))
                    (votes-against (get votes-against proposal))
                    (total-votes (+ votes-for votes-against))
                )
                (ok (> votes-for votes-against))
            )
        (err err-proposal-not-found)
    )
)

;; Public Functions

;; Initialize company
(define-public (initialize-company (name (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set company-name name)
        (ok true)
    )
)

;; Add employee
(define-public (add-employee (employee principal) (role (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? employees employee)) err-already-employee)
        (map-set employees employee {
            active: true,
            role: role,
            participation-points: u0,
            joined-at: stacks-block-height
        })
        (var-set total-employees (+ (var-get total-employees) u1))
        (ok true)
    )
)

;; Deactivate employee
(define-public (deactivate-employee (employee principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (match (map-get? employees employee)
            emp
                (begin
                    (map-set employees employee (merge emp {active: false}))
                    (var-set total-employees (- (var-get total-employees) u1))
                    (ok true)
                )
            err-not-employee
        )
    )
)

;; Create proposal
(define-public (create-proposal
    (title (string-ascii 200))
    (description (string-utf8 1000))
    (proposal-type uint))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height voting-period))
        )
        (asserts! (is-employee tx-sender) err-not-employee)
        (asserts! (<= proposal-type proposal-type-policy) err-invalid-proposal)
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: proposal-type,
            votes-for: u0,
            votes-against: u0,
            start-block: start-block,
            end-block: end-block,
            executed: false,
            passed: false,
            total-voters: u0
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Cast vote
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (employee (unwrap! (map-get? employees tx-sender) err-not-employee))
        )
        (asserts! (is-employee tx-sender) err-not-employee)
        (asserts! (not (has-voted proposal-id tx-sender)) err-already-voted)
        (asserts! (unwrap! (is-voting-active proposal-id) err-voting-closed) err-voting-closed)

        ;; Record vote
        (map-set votes {proposal-id: proposal-id, voter: tx-sender}
            {vote: vote-for, voted-at: stacks-block-height}
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for (+ (get votes-for proposal) u1) (get votes-for proposal)),
                votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) u1)),
                total-voters: (+ (get total-voters proposal) u1)
            })
        )

        ;; Reward participation
        (map-set employees tx-sender
            (merge employee {
                participation-points: (+ (get participation-points employee) participation-reward)
            })
        )

        (ok true)
    )
)

;; Execute proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (current-block stacks-block-height)
            (participation-rate (unwrap! (get-participation-rate proposal-id) err-proposal-not-found))
        )
        (asserts! (>= current-block (get end-block proposal)) err-voting-closed)
        (asserts! (not (get executed proposal)) err-voting-closed)
        (asserts! (>= participation-rate min-participation-percentage) err-insufficient-participation)

        (let
            (
                (result (unwrap! (calculate-result proposal-id) err-proposal-not-found))
            )
            ;; Mark proposal as executed
            (map-set proposals proposal-id
                (merge proposal {
                    executed: true,
                    passed: result
                })
            )

            (ok result)
        )
    )
)

;; Create policy from approved proposal
(define-public (create-policy-from-proposal
    (proposal-id uint)
    (title (string-ascii 200))
    (content (string-utf8 2000)))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (policy-id (+ (var-get policy-counter) u1))
        )
        (asserts! (get executed proposal) err-invalid-proposal)
        (asserts! (get passed proposal) err-invalid-proposal)
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set policies policy-id {
            title: title,
            content: content,
            policy-type: (get proposal-type proposal),
            created-by: (get proposer proposal),
            created-at: stacks-block-height,
            updated-at: stacks-block-height,
            active: true,
            proposal-id: proposal-id
        })

        ;; Store initial version
        (map-set policy-history {policy-id: policy-id, version: u1}
            {
                content: content,
                updated-by: (get proposer proposal),
                updated-at: stacks-block-height
            }
        )

        (var-set policy-counter policy-id)
        (ok policy-id)
    )
)

;; Update existing policy
(define-public (update-policy
    (policy-id uint)
    (new-content (string-utf8 2000))
    (proposal-id uint))
    (let
        (
            (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (get executed proposal) err-invalid-proposal)
        (asserts! (get passed proposal) err-invalid-proposal)
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        ;; Update policy
        (map-set policies policy-id
            (merge policy {
                content: new-content,
                updated-at: stacks-block-height,
                proposal-id: proposal-id
            })
        )

        (ok true)
    )
)

;; Deactivate policy
(define-public (deactivate-policy (policy-id uint))
    (let
        (
            (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set policies policy-id
            (merge policy {active: false, updated-at: stacks-block-height})
        )
        (ok true)
    )
)
