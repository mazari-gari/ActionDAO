;; title: ActionDAO
;; version: 1.0.0
;; summary: Climate policy adoption protocol with carbon reduction targets
;; description: A DAO for proposing, voting on, and tracking climate policies with measurable carbon reduction targets

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-proposal-not-passed (err u106))
(define-constant err-already-executed (err u107))
(define-constant err-invalid-target (err u108))
(define-constant err-insufficient-votes (err u109))

;; Voting parameters
(define-constant voting-period u1440) ;; blocks (~10 days)
(define-constant quorum-percentage u20) ;; 20% of members must vote
(define-constant approval-threshold u51) ;; 51% approval required

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var member-count uint u0)
(define-data-var total-carbon-reduction-target uint u0) ;; in metric tons CO2

;; data maps
;;

;; Member registry
(define-map members
    principal
    {
        joined-at: uint,
        voting-power: uint,
        active: bool
    }
)

;; Climate policy proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        carbon-reduction-target: uint, ;; metric tons CO2
        policy-category: (string-ascii 50), ;; e.g., "renewable-energy", "transportation", "industry"
        implementation-timeline: uint, ;; in blocks
        created-at: uint,
        voting-ends-at: uint,
        yes-votes: uint,
        no-votes: uint,
        executed: bool,
        passed: bool
    }
)

;; Track who voted on which proposal
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, voted-at: uint}
)

;; Track carbon reduction achievements
(define-map carbon-achievements
    uint ;; proposal-id
    {
        target: uint,
        achieved: uint,
        last-updated: uint,
        verified: bool
    }
)

;; public functions
;;

;; Join the DAO as a member
(define-public (join-dao)
    (let
        (
            (sender tx-sender)
        )
        (asserts! (is-none (map-get? members sender)) err-already-member)
        (map-set members sender {
            joined-at: stacks-block-height,
            voting-power: u1,
            active: true
        })
        (var-set member-count (+ (var-get member-count) u1))
        (ok true)
    )
)

;; Leave the DAO
(define-public (leave-dao)
    (let
        (
            (sender tx-sender)
            (member-data (unwrap! (map-get? members sender) err-not-member))
        )
        (map-set members sender (merge member-data {active: false}))
        (var-set member-count (- (var-get member-count) u1))
        (ok true)
    )
)

;; Create a new climate policy proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (carbon-reduction-target uint)
    (policy-category (string-ascii 50))
    (implementation-timeline uint)
)
    (let
        (
            (sender tx-sender)
            (new-proposal-id (+ (var-get proposal-count) u1))
            (member-data (unwrap! (map-get? members sender) err-not-member))
        )
        (asserts! (get active member-data) err-not-member)
        (asserts! (> carbon-reduction-target u0) err-invalid-target)

        (map-set proposals new-proposal-id {
            proposer: sender,
            title: title,
            description: description,
            carbon-reduction-target: carbon-reduction-target,
            policy-category: policy-category,
            implementation-timeline: implementation-timeline,
            created-at: stacks-block-height,
            voting-ends-at: (+ stacks-block-height voting-period),
            yes-votes: u0,
            no-votes: u0,
            executed: false,
            passed: false
        })

        (map-set carbon-achievements new-proposal-id {
            target: carbon-reduction-target,
            achieved: u0,
            last-updated: stacks-block-height,
            verified: false
        })

        (var-set proposal-count new-proposal-id)
        (ok new-proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
    (let
        (
            (sender tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (member-data (unwrap! (map-get? members sender) err-not-member))
            (vote-key {proposal-id: proposal-id, voter: sender})
        )
        (asserts! (get active member-data) err-not-member)
        (asserts! (is-none (map-get? votes vote-key)) err-already-voted)
        (asserts! (<= stacks-block-height (get voting-ends-at proposal)) err-voting-closed)

        (let
            (
                (voting-power (get voting-power member-data))
            )
            (map-set votes vote-key {
                vote: vote-yes,
                voted-at: stacks-block-height
            })

            (map-set proposals proposal-id
                (merge proposal {
                    yes-votes: (if vote-yes
                        (+ (get yes-votes proposal) voting-power)
                        (get yes-votes proposal)),
                    no-votes: (if (not vote-yes)
                        (+ (get no-votes proposal) voting-power)
                        (get no-votes proposal))
                })
            )
            (ok true)
        )
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
            (total-members (var-get member-count))
        )
        (asserts! (> stacks-block-height (get voting-ends-at proposal)) err-voting-closed)
        (asserts! (not (get executed proposal)) err-already-executed)

        ;; Check quorum
        (asserts! (>= (* total-votes u100) (* total-members quorum-percentage)) err-insufficient-votes)

        ;; Check if passed
        (let
            (
                (approval-rate (/ (* (get yes-votes proposal) u100) total-votes))
                (passed (>= approval-rate approval-threshold))
            )
            (map-set proposals proposal-id
                (merge proposal {
                    executed: true,
                    passed: passed
                })
            )

            ;; If passed, add to total carbon reduction target
            (if passed
                (var-set total-carbon-reduction-target
                    (+ (var-get total-carbon-reduction-target)
                       (get carbon-reduction-target proposal)))
                true
            )

            (ok passed)
        )
    )
)

;; Update carbon reduction achievement (owner only for verification)
(define-public (update-carbon-achievement
    (proposal-id uint)
    (achieved-amount uint)
    (verified bool)
)
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (achievement (unwrap! (map-get? carbon-achievements proposal-id) err-proposal-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (get passed proposal) err-proposal-not-passed)
        (asserts! (<= achieved-amount (get target achievement)) err-invalid-target)

        (map-set carbon-achievements proposal-id
            (merge achievement {
                achieved: achieved-amount,
                last-updated: stacks-block-height,
                verified: verified
            })
        )
        (ok true)
    )
)

;; read only functions
;;

;; Get member information
(define-read-only (get-member (member principal))
    (map-get? members member)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get carbon achievement
(define-read-only (get-carbon-achievement (proposal-id uint))
    (map-get? carbon-achievements proposal-id)
)

;; Get total member count
(define-read-only (get-member-count)
    (ok (var-get member-count))
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get total carbon reduction target
(define-read-only (get-total-carbon-target)
    (ok (var-get total-carbon-reduction-target))
)

;; Check if a member has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get proposal voting status
(define-read-only (get-voting-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok {
            is-open: (<= stacks-block-height (get voting-ends-at proposal)),
            yes-votes: (get yes-votes proposal),
            no-votes: (get no-votes proposal),
            total-votes: (+ (get yes-votes proposal) (get no-votes proposal)),
            executed: (get executed proposal),
            passed: (get passed proposal)
        })
        err-proposal-not-found
    )
)

;; private functions
;;
