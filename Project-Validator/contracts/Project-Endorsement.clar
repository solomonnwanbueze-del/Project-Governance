;; Decentralized Project Verification Protocol
;; A community-governed system for verifying and listing blockchain projects through stake-weighted voting

;; Core contract identifiers
(define-constant deployer-address tx-sender)

;; Authorization and validation errors
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-PROJECT-ALREADY-EXISTS (err u101))
(define-constant ERR-PROJECT-NOT-FOUND (err u102))
(define-constant ERR-INVALID-PROJECT-STATUS (err u103))
(define-constant ERR-DUPLICATE-VOTE (err u104))
(define-constant ERR-VOTING-PERIOD-ENDED (err u105))
(define-constant ERR-INSUFFICIENT-STAKE-AMOUNT (err u106))
(define-constant ERR-INVALID-VOTE-TYPE (err u107))
(define-constant ERR-NOT-GOVERNANCE-MEMBER (err u108))
(define-constant ERR-PROJECT-ALREADY-VERIFIED (err u109))
(define-constant ERR-VOTING-STILL-ACTIVE (err u110))
(define-constant ERR-INVALID-APPROVAL-THRESHOLD (err u111))
(define-constant ERR-INVALID-VOTING-DURATION (err u112))
(define-constant ERR-ALREADY-GOVERNANCE-MEMBER (err u113))
(define-constant ERR-ZERO-STAKE-NOT-ALLOWED (err u114))
(define-constant ERR-EMPTY-PROJECT-NAME (err u115))
(define-constant ERR-EMPTY-PROJECT-DESCRIPTION (err u116))
(define-constant ERR-EMPTY-WEBSITE-URL (err u117))
(define-constant ERR-EMPTY-REPOSITORY-URL (err u118))

;; Project lifecycle states
(define-constant project-status-pending "pending")
(define-constant project-status-active-voting "voting")
(define-constant project-status-verified "verified")
(define-constant project-status-rejected "rejected")

;; Voting decision types
(define-constant vote-type-approve u1)
(define-constant vote-type-reject u2)
(define-constant vote-type-abstain u3)

;; Project registry with comprehensive metadata
(define-map project-registry
  { project-id: uint }
  {
    project-creator: principal,
    project-name: (string-ascii 64),
    project-description: (string-ascii 256),
    project-website-url: (string-ascii 128),
    project-repository-url: (string-ascii 128),
    current-status: (string-ascii 16),
    approval-vote-count: uint,
    rejection-vote-count: uint,
    total-vote-count: uint,
    voting-period-start-height: uint,
    voting-period-end-height: uint,
    submission-block-height: uint,
    verification-block-height: (optional uint)
  }
)

;; Individual vote records for transparency and duplicate prevention
(define-map vote-ledger
  { project-id: uint, voter-address: principal }
  {
    selected-vote-type: uint,
    vote-weight-amount: uint,
    vote-block-height: uint
  }
)

;; Governance participant registry with stake and reputation tracking
(define-map governance-participant-registry
  { participant-address: principal }
  {
    staked-amount: uint,
    reputation-score: uint,
    membership-start-height: uint,
    total-votes-cast: uint
  }
)

;; Protocol configuration variables
(define-data-var next-project-identifier uint u0)
(define-data-var required-approval-percentage uint u6000) ;; 60.00% in basis points
(define-data-var minimum-vote-threshold uint u5)
(define-data-var voting-duration-blocks uint u1440) ;; Approximately 10 days at 10-minute block intervals
(define-data-var minimum-governance-stake uint u1000000) ;; Entry requirement in microSTX
(define-data-var active-member-count uint u0)

;; Verify deployer privileges
(define-private (has-deployer-privileges)
  (is-eq tx-sender deployer-address)
)

;; Verify project ownership
(define-private (is-authorized-project-creator (project-id uint))
  (match (map-get? project-registry { project-id: project-id })
    project-data (is-eq tx-sender (get project-creator project-data))
    false
  )
)

;; Verify governance membership status
(define-private (has-governance-membership)
  (match (map-get? governance-participant-registry { participant-address: tx-sender })
    participant-data true
    false
  )
)

;; Retrieve participant's staked amount
(define-private (get-participant-stake (participant-address principal))
  (match (map-get? governance-participant-registry { participant-address: participant-address })
    participant-data (get staked-amount participant-data)
    u0
  )
)

;; Validate project name is not empty
(define-private (is-valid-project-name (name-input (string-ascii 64)))
  (> (len name-input) u0)
)

;; Validate project description is not empty
(define-private (is-valid-project-description (description-input (string-ascii 256)))
  (> (len description-input) u0)
)

;; Validate website URL is not empty
(define-private (is-valid-website-url (url-input (string-ascii 128)))
  (> (len url-input) u0)
)

;; Validate repository URL is not empty
(define-private (is-valid-repository-url (url-input (string-ascii 128)))
  (> (len url-input) u0)
)

;; Register as governance participant by staking STX
(define-public (register-as-governance-member (initial-stake-amount uint))
  (let
    (
      (registration-block-height stacks-block-height)
    )
    (asserts! (>= initial-stake-amount (var-get minimum-governance-stake)) (err ERR-INSUFFICIENT-STAKE-AMOUNT))
    (asserts! (not (has-governance-membership)) (err ERR-ALREADY-GOVERNANCE-MEMBER))
    
    (map-set governance-participant-registry
      { participant-address: tx-sender }
      {
        staked-amount: initial-stake-amount,
        reputation-score: u0,
        membership-start-height: registration-block-height,
        total-votes-cast: u0
      }
    )
    
    (var-set active-member-count (+ (var-get active-member-count) u1))
    
    (ok initial-stake-amount)
  )
)

;; Add additional stake to existing governance position
(define-public (add-governance-stake (stake-increase-amount uint))
  (let
    (
      (participant-data (unwrap! (map-get? governance-participant-registry { participant-address: tx-sender }) (err ERR-NOT-GOVERNANCE-MEMBER)))
      (existing-stake-amount (get staked-amount participant-data))
    )
    (asserts! (> stake-increase-amount u0) (err ERR-ZERO-STAKE-NOT-ALLOWED))
    
    (map-set governance-participant-registry
      { participant-address: tx-sender }
      (merge participant-data {
        staked-amount: (+ existing-stake-amount stake-increase-amount)
      })
    )
    
    (ok (+ existing-stake-amount stake-increase-amount))
  )
)

;; Exit governance and reclaim staked tokens
(define-public (withdraw-from-governance)
  (let
    (
      (participant-data (unwrap! (map-get? governance-participant-registry { participant-address: tx-sender }) (err ERR-NOT-GOVERNANCE-MEMBER)))
      (withdrawal-amount (get staked-amount participant-data))
    )
    (map-delete governance-participant-registry { participant-address: tx-sender })
    
    (var-set active-member-count (- (var-get active-member-count) u1))
    
    (ok withdrawal-amount)
  )
)

;; Register new project for community verification
(define-public (register-project-for-verification (project-name (string-ascii 64)) (project-description (string-ascii 256)) (website-url (string-ascii 128)) (repository-url (string-ascii 128)))
  (let
    (
      (assigned-project-id (+ (var-get next-project-identifier) u1))
      (submission-block-height stacks-block-height)
      (validated-name project-name)
      (validated-description project-description)
      (validated-website website-url)
      (validated-repository repository-url)
    )
    (asserts! (is-valid-project-name validated-name) (err ERR-EMPTY-PROJECT-NAME))
    (asserts! (is-valid-project-description validated-description) (err ERR-EMPTY-PROJECT-DESCRIPTION))
    (asserts! (is-valid-website-url validated-website) (err ERR-EMPTY-WEBSITE-URL))
    (asserts! (is-valid-repository-url validated-repository) (err ERR-EMPTY-REPOSITORY-URL))
    
    (map-set project-registry
      { project-id: assigned-project-id }
      {
        project-creator: tx-sender,
        project-name: validated-name,
        project-description: validated-description,
        project-website-url: validated-website,
        project-repository-url: validated-repository,
        current-status: project-status-pending,
        approval-vote-count: u0,
        rejection-vote-count: u0,
        total-vote-count: u0,
        voting-period-start-height: u0,
        voting-period-end-height: u0,
        submission-block-height: submission-block-height,
        verification-block-height: none
      }
    )
    
    (var-set next-project-identifier assigned-project-id)
    (ok assigned-project-id)
  )
)