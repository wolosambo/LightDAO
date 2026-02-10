;; LightDAO - Blockchain Streetlight DAO Contract
;; A decentralized autonomous organization for managing shared streetlight infrastructure

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-streetlight-not-found (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-proposal-expired (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-invalid-proposal-type (err u108))
(define-constant err-unauthorized (err u109))
(define-constant err-streetlight-exists (err u110))

;; Proposal types
(define-constant proposal-type-streetlight u1)
(define-constant proposal-type-maintenance u2)
(define-constant proposal-type-funding u3)

;; Streetlight status constants
(define-constant status-active u1)
(define-constant status-maintenance u2)
(define-constant status-broken u3)
(define-constant status-decommissioned u4)

;; Data Variables
(define-data-var next-streetlight-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var treasury-balance uint u0)
(define-data-var total-members uint u0)

;; Data Maps
;; Member registry with voting power and reputation
(define-map dao-members
  principal
  {
    joined-at: uint,
    reputation: uint,
    voting-power: uint,
    total-contributions: uint,
    proposals-submitted: uint,
    votes-cast: uint
  }
)

;; Streetlight registry with location and status information
(define-map streetlights
  uint
  {
    location-lat: int,
    location-lng: int,
    installed-at: uint,
    last-maintenance: uint,
    status: uint,
    maintenance-cost: uint,
    installation-cost: uint,
    energy-consumption: uint,
    light-type: (string-ascii 50),
    maintainer: principal
  }
)

;; Proposal registry for governance decisions
(define-map proposals
  uint
  {
    proposer: principal,
    proposal-type: uint,
    streetlight-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-amount: uint,
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    approval-threshold: uint
  }
)

;; Track votes to prevent double voting
(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

;; Track member contributions to treasury
(define-map member-contributions
  principal
  uint
)

;; Maintenance history for streetlights
(define-map maintenance-history
  { streetlight-id: uint, maintenance-id: uint }
  {
    performed-at: uint,
    cost: uint,
    maintainer: principal,
    description: (string-ascii 200)
  }
)

;; Private Functions
(define-private (is-dao-member (user principal))
  (is-some (map-get? dao-members user))
)

(define-private (get-current-block-height)
  stacks-block-height
)

(define-private (calculate-voting-power (member principal))
  (match (map-get? dao-members member)
    member-data (+ (get voting-power member-data) (/ (get reputation member-data) u10))
    u0
  )
)

(define-private (update-member-reputation (member principal) (points uint))
  (match (map-get? dao-members member)
    member-data
    (map-set dao-members member
      (merge member-data { reputation: (+ (get reputation member-data) points) })
    )
    false
  )
)

;; Public Functions

;; Join the DAO as a new member
(define-public (join-dao)
  (let (
    (caller tx-sender)
    (current-height (get-current-block-height))
  )
    (asserts! (not (is-dao-member caller)) err-already-member)
    (map-set dao-members caller
      {
        joined-at: current-height,
        reputation: u10,
        voting-power: u1,
        total-contributions: u0,
        proposals-submitted: u0,
        votes-cast: u0
      }
    )
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

;; Propose a new streetlight installation
(define-public (propose-streetlight (lat int) (lng int) (title (string-ascii 100)) (description (string-ascii 500)) (installation-cost uint) (light-type (string-ascii 50)))
  (let (
    (caller tx-sender)
    (proposal-id (var-get next-proposal-id))
    (current-height (get-current-block-height))
    (voting-period u144) ;; ~24 hours in blocks
  )
    (asserts! (is-dao-member caller) err-not-member)
    (map-set proposals proposal-id
      {
        proposer: caller,
        proposal-type: proposal-type-streetlight,
        streetlight-id: u0, ;; New streetlight
        title: title,
        description: description,
        funding-amount: installation-cost,
        created-at: current-height,
        voting-ends-at: (+ current-height voting-period),
        votes-for: u0,
        votes-against: u0,
        executed: false,
        approval-threshold: u51 ;; 51% approval needed
      }
    )
    (var-set next-proposal-id (+ proposal-id u1))
    ;; Update proposer's stats
    (match (map-get? dao-members caller)
      member-data
      (map-set dao-members caller
        (merge member-data { proposals-submitted: (+ (get proposals-submitted member-data) u1) })
      )
      false
    )
    (ok proposal-id)
  )
)

;; Propose maintenance for existing streetlight
(define-public (propose-maintenance (streetlight-id uint) (title (string-ascii 100)) (description (string-ascii 500)) (maintenance-cost uint))
  (let (
    (caller tx-sender)
    (proposal-id (var-get next-proposal-id))
    (current-height (get-current-block-height))
    (voting-period u144)
  )
    (asserts! (is-dao-member caller) err-not-member)
    (asserts! (is-some (map-get? streetlights streetlight-id)) err-streetlight-not-found)
    (map-set proposals proposal-id
      {
        proposer: caller,
        proposal-type: proposal-type-maintenance,
        streetlight-id: streetlight-id,
        title: title,
        description: description,
        funding-amount: maintenance-cost,
        created-at: current-height,
        voting-ends-at: (+ current-height voting-period),
        votes-for: u0,
        votes-against: u0,
        executed: false,
        approval-threshold: u51
      }
    )
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (support bool))
  (let (
    (caller tx-sender)
    (current-height (get-current-block-height))
    (voter-power (calculate-voting-power caller))
  )
    (asserts! (is-dao-member caller) err-not-member)
    (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: caller })) err-already-voted)
    
    (match (map-get? proposals proposal-id)
      proposal-data
      (begin
        (asserts! (< current-height (get voting-ends-at proposal-data)) err-proposal-expired)
        ;; Record the vote
        (map-set proposal-votes { proposal-id: proposal-id, voter: caller }
          { vote: support, voting-power: voter-power }
        )
        ;; Update proposal vote counts
        (if support
          (map-set proposals proposal-id
            (merge proposal-data { votes-for: (+ (get votes-for proposal-data) voter-power) })
          )
          (map-set proposals proposal-id
            (merge proposal-data { votes-against: (+ (get votes-against proposal-data) voter-power) })
          )
        )
        ;; Update voter stats
        (match (map-get? dao-members caller)
          member-data
          (map-set dao-members caller
            (merge member-data { votes-cast: (+ (get votes-cast member-data) u1) })
          )
          false
        )
        (update-member-reputation caller u1)
        (ok true)
      )
      err-proposal-not-found
    )
  )
)

;; Contribute STX to the treasury
(define-public (contribute-funds (amount uint))
  (let (
    (caller tx-sender)
  )
    (asserts! (> amount u0) err-insufficient-funds)
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    ;; Track member contribution
    (map-set member-contributions caller
      (+ (default-to u0 (map-get? member-contributions caller)) amount)
    )
    ;; Update member stats
    (match (map-get? dao-members caller)
      member-data
      (map-set dao-members caller
        (merge member-data {
          total-contributions: (+ (get total-contributions member-data) amount),
          reputation: (+ (get reputation member-data) (/ amount u1000000)) ;; 1 rep per STX
        })
      )
      false
    )
    (ok true)
  )
)

;; Update streetlight status (for maintenance workers)
(define-public (update-streetlight-status (streetlight-id uint) (new-status uint))
  (let (
    (caller tx-sender)
  )
    (asserts! (is-dao-member caller) err-not-member)
    (match (map-get? streetlights streetlight-id)
      streetlight-data
      (begin
        (map-set streetlights streetlight-id
          (merge streetlight-data { status: new-status })
        )
        (update-member-reputation caller u2)
        (ok true)
      )
      err-streetlight-not-found
    )
  )
)

;; Admin function to add approved streetlight
(define-public (add-streetlight (lat int) (lng int) (light-type (string-ascii 50)) (installation-cost uint) (maintainer principal))
  (let (
    (streetlight-id (var-get next-streetlight-id))
    (current-height (get-current-block-height))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set streetlights streetlight-id
      {
        location-lat: lat,
        location-lng: lng,
        installed-at: current-height,
        last-maintenance: current-height,
        status: status-active,
        maintenance-cost: u0,
        installation-cost: installation-cost,
        energy-consumption: u0,
        light-type: light-type,
        maintainer: maintainer
      }
    )
    (var-set next-streetlight-id (+ streetlight-id u1))
    (ok streetlight-id)
  )
)

;; Emergency withdrawal function (admin only)
(define-public (emergency-withdraw (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get treasury-balance)) err-insufficient-funds)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Read-only Functions

;; Get streetlight information
(define-read-only (get-streetlight (streetlight-id uint))
  (map-get? streetlights streetlight-id)
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get member information
(define-read-only (get-member-info (member principal))
  (map-get? dao-members member)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

;; Get total members count
(define-read-only (get-total-members)
  (var-get total-members)
)

;; Check if proposal has passed
(define-read-only (proposal-passed (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal-data
    (let (
      (total-votes (+ (get votes-for proposal-data) (get votes-against proposal-data)))
      (approval-rate (if (> total-votes u0) (/ (* (get votes-for proposal-data) u100) total-votes) u0))
    )
      (>= approval-rate (get approval-threshold proposal-data))
    )
    false
  )
)

;; Get vote information for a proposal
(define-read-only (get-proposal-votes (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal-data
    (ok {
      votes-for: (get votes-for proposal-data),
      votes-against: (get votes-against proposal-data),
      total-votes: (+ (get votes-for proposal-data) (get votes-against proposal-data))
    })
    err-proposal-not-found
  )
)

;; Get member contribution amount
(define-read-only (get-member-contribution (member principal))
  (default-to u0 (map-get? member-contributions member))
)

;; Check if user has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))
)

;; Get next streetlight ID
(define-read-only (get-next-streetlight-id)
  (var-get next-streetlight-id)
)

;; Get next proposal ID
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

