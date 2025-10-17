;; Innovation Safety Rewards Contract
;; Token-based incentive system for researchers prioritizing patient safety in gene therapy development

;; Define the safety token
(define-fungible-token safety-token)

;; Constants
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-INSUFFICIENT-BALANCE (err u401))
(define-constant ERR-INVALID-PARAMETERS (err u402))
(define-constant ERR-RESEARCHER-NOT-FOUND (err u403))
(define-constant ERR-REWARD-ALREADY-CLAIMED (err u404))
(define-constant ERR-PROTOCOL-NOT-ELIGIBLE (err u405))
(define-constant ERR-EVALUATION-PENDING (err u406))
(define-constant ERR-MINIMUM-NOT-MET (err u407))
(define-constant ERR-TOKEN-TRANSFER-FAILED (err u408))

;; Reward tier thresholds
(define-constant TIER-BRONZE u70)    ;; 70+ safety score
(define-constant TIER-SILVER u85)    ;; 85+ safety score
(define-constant TIER-GOLD u95)      ;; 95+ safety score
(define-constant TIER-PLATINUM u99)  ;; 99+ safety score

;; Reward amounts (in microTokens)
(define-constant REWARD-BRONZE u1000000)      ;; 1 token
(define-constant REWARD-SILVER u5000000)      ;; 5 tokens
(define-constant REWARD-GOLD u15000000)       ;; 15 tokens
(define-constant REWARD-PLATINUM u50000000)   ;; 50 tokens
(define-constant REWARD-INNOVATION u100000000) ;; 100 tokens for breakthrough

;; Evaluation criteria weights
(define-constant WEIGHT-SAFETY-SCORE u30)
(define-constant WEIGHT-ADVERSE-EVENTS u25)
(define-constant WEIGHT-OUTCOME-VERIFICATION u20)
(define-constant WEIGHT-INNOVATION u15)
(define-constant WEIGHT-TRANSPARENCY u10)

;; Token distribution caps
(define-constant MAX-TOTAL-SUPPLY u1000000000000) ;; 1M tokens in microTokens
(define-constant ANNUAL-MINT-CAP u100000000000)   ;; 100K tokens per year

;; Data Variables
(define-data-var contract-owner principal tx-sender)
(define-data-var total-rewards-distributed uint u0)
(define-data-var evaluation-counter uint u0)
(define-data-var current-year uint u1)
(define-data-var annual-minted uint u0)
(define-data-var governance-threshold uint u5) ;; Min evaluators for consensus

;; Data Maps

;; Researcher performance tracking
(define-map researcher-profiles
  { researcher: principal }
  {
    total-protocols: uint,
    safety-score: uint,
    innovation-score: uint,
    transparency-score: uint,
    total-rewards: uint,
    reputation-level: uint,
    last-evaluation: uint,
    active-status: bool
  }
)

;; Protocol safety evaluations
(define-map protocol-evaluations
  { protocol-id: uint }
  {
    researcher: principal,
    safety-metrics: {
      participant-count: uint,
      adverse-event-rate: uint,
      severe-event-count: uint,
      outcome-success-rate: uint,
      verification-completeness: uint
    },
    innovation-metrics: {
      novelty-score: uint,
      therapeutic-potential: uint,
      technical-advancement: uint
    },
    transparency-metrics: {
      data-sharing: uint,
      reporting-timeliness: uint,
      protocol-documentation: uint
    },
    overall-score: uint,
    reward-tier: uint,
    evaluation-status: uint,
    evaluator-count: uint,
    consensus-reached: bool,
    evaluation-date: uint
  }
)

;; Reward claims and distribution
(define-map reward-claims
  { claim-id: uint }
  {
    researcher: principal,
    protocol-id: uint,
    reward-amount: uint,
    reward-tier: uint,
    claim-date: uint,
    distribution-date: uint,
    status: uint
  }
)

;; Community evaluation submissions
(define-map evaluation-submissions
  { submission-id: uint }
  {
    protocol-id: uint,
    evaluator: principal,
    safety-rating: uint,
    innovation-rating: uint,
    transparency-rating: uint,
    detailed-assessment: (string-ascii 500),
    confidence-level: uint,
    submitted-at: uint
  }
)

;; Authorized evaluators
(define-map authorized-evaluators
  { evaluator: principal }
  {
    institution: (string-ascii 100),
    expertise-areas: (list 5 (string-ascii 50)),
    evaluation-count: uint,
    accuracy-rating: uint,
    reputation-score: uint,
    authorized-at: uint
  }
)

;; Token governance parameters
(define-map governance-proposals
  { proposal-id: uint }
  {
    proposer: principal,
    proposal-type: (string-ascii 50),
    description: (string-ascii 400),
    parameter-changes: (string-ascii 200),
    votes-for: uint,
    votes-against: uint,
    voting-deadline: uint,
    status: uint,
    created-at: uint
  }
)

;; Innovation breakthrough tracking
(define-map breakthrough-innovations
  { innovation-id: uint }
  {
    protocol-id: uint,
    researcher: principal,
    innovation-type: (string-ascii 50),
    impact-assessment: (string-ascii 400),
    safety-improvement: uint,
    potential-benefit: uint,
    validation-status: uint,
    reward-multiplier: uint,
    recognized-at: uint
  }
)

;; Public Functions

;; Initialize researcher profile
(define-public (initialize-researcher-profile)
  (let (
    (researcher tx-sender)
  )
    (asserts! (is-none (map-get? researcher-profiles { researcher: researcher })) ERR-INVALID-PARAMETERS)
    
    (map-set researcher-profiles
      { researcher: researcher }
      {
        total-protocols: u0,
        safety-score: u50,
        innovation-score: u50,
        transparency-score: u50,
        total-rewards: u0,
        reputation-level: u1,
        last-evaluation: u0,
        active-status: true
      }
    )
    
    ;; Mint initial tokens to encourage participation
    (try! (ft-mint? safety-token u1000000 researcher))
    
    (ok true)
  )
)

;; Submit protocol for evaluation
(define-public (submit-protocol-evaluation
  (protocol-id uint)
  (participant-count uint)
  (adverse-event-rate uint)
  (severe-event-count uint)
  (outcome-success-rate uint)
  (verification-completeness uint)
  (novelty-score uint)
  (therapeutic-potential uint)
  (technical-advancement uint)
  (data-sharing uint)
  (reporting-timeliness uint)
  (protocol-documentation uint)
)
  (let (
    (researcher tx-sender)
    (researcher-profile (unwrap! (map-get? researcher-profiles { researcher: researcher }) ERR-RESEARCHER-NOT-FOUND))
  )
    ;; Validate all scores are within range
    (asserts! (and
      (<= adverse-event-rate u100)
      (<= outcome-success-rate u100)
      (<= verification-completeness u100)
      (<= novelty-score u100)
      (<= therapeutic-potential u100)
      (<= technical-advancement u100)
      (<= data-sharing u100)
      (<= reporting-timeliness u100)
      (<= protocol-documentation u100)
    ) ERR-INVALID-PARAMETERS)
    
    ;; Calculate overall score
    (let (
      (safety-component (calculate-safety-score adverse-event-rate severe-event-count outcome-success-rate verification-completeness))
      (innovation-component (calculate-innovation-score novelty-score therapeutic-potential technical-advancement))
      (transparency-component (calculate-transparency-score data-sharing reporting-timeliness protocol-documentation))
      (overall-score (calculate-overall-score safety-component innovation-component transparency-component))
      (reward-tier (determine-reward-tier overall-score))
    )
      ;; Create evaluation record
      (map-set protocol-evaluations
        { protocol-id: protocol-id }
        {
          researcher: researcher,
          safety-metrics: {
            participant-count: participant-count,
            adverse-event-rate: adverse-event-rate,
            severe-event-count: severe-event-count,
            outcome-success-rate: outcome-success-rate,
            verification-completeness: verification-completeness
          },
          innovation-metrics: {
            novelty-score: novelty-score,
            therapeutic-potential: therapeutic-potential,
            technical-advancement: technical-advancement
          },
          transparency-metrics: {
            data-sharing: data-sharing,
            reporting-timeliness: reporting-timeliness,
            protocol-documentation: protocol-documentation
          },
          overall-score: overall-score,
          reward-tier: reward-tier,
          evaluation-status: u0,
          evaluator-count: u0,
          consensus-reached: false,
          evaluation-date: stacks-block-height
        }
      )
      
      ;; Update researcher profile
      (map-set researcher-profiles
        { researcher: researcher }
        (merge researcher-profile {
          total-protocols: (+ (get total-protocols researcher-profile) u1),
          safety-score: (/ (+ (* (get safety-score researcher-profile) (get total-protocols researcher-profile)) safety-component) (+ (get total-protocols researcher-profile) u1)),
          innovation-score: (/ (+ (* (get innovation-score researcher-profile) (get total-protocols researcher-profile)) innovation-component) (+ (get total-protocols researcher-profile) u1)),
          transparency-score: (/ (+ (* (get transparency-score researcher-profile) (get total-protocols researcher-profile)) transparency-component) (+ (get total-protocols researcher-profile) u1)),
          last-evaluation: stacks-block-height
        })
      )
      
      (ok protocol-id)
    )
  )
)

;; Claim safety rewards
(define-public (claim-safety-reward (protocol-id uint))
  (let (
    (evaluation (unwrap! (map-get? protocol-evaluations { protocol-id: protocol-id }) ERR-PROTOCOL-NOT-ELIGIBLE))
    (researcher (get researcher evaluation))
    (claim-id (+ (var-get evaluation-counter) u1))
  )
    ;; Verify claimant is the researcher
    (asserts! (is-eq tx-sender researcher) ERR-NOT-AUTHORIZED)
    
    ;; Verify evaluation is complete and meets minimum threshold
    (asserts! (and
      (get consensus-reached evaluation)
      (>= (get overall-score evaluation) TIER-BRONZE)
    ) ERR-PROTOCOL-NOT-ELIGIBLE)
    
    ;; Calculate reward amount
    (let (
      (reward-amount (calculate-reward-amount (get reward-tier evaluation) (get overall-score evaluation)))
    )
      ;; Verify minting cap
      (asserts! (<= (+ (var-get annual-minted) reward-amount) ANNUAL-MINT-CAP) ERR-MINIMUM-NOT-MET)
      
      ;; Create claim record
      (map-set reward-claims
        { claim-id: claim-id }
        {
          researcher: researcher,
          protocol-id: protocol-id,
          reward-amount: reward-amount,
          reward-tier: (get reward-tier evaluation),
          claim-date: stacks-block-height,
          distribution-date: stacks-block-height,
          status: u1
        }
      )
      
      ;; Mint and distribute tokens
      (try! (ft-mint? safety-token reward-amount researcher))
      
      ;; Update tracking variables
      (var-set evaluation-counter claim-id)
      (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))
      (var-set annual-minted (+ (var-get annual-minted) reward-amount))
      
      ;; Update researcher total rewards
      (let (
        (researcher-profile (unwrap! (map-get? researcher-profiles { researcher: researcher }) ERR-RESEARCHER-NOT-FOUND))
      )
        (map-set researcher-profiles
          { researcher: researcher }
          (merge researcher-profile {
            total-rewards: (+ (get total-rewards researcher-profile) reward-amount),
            reputation-level: (calculate-reputation-level (+ (get total-rewards researcher-profile) reward-amount))
          })
        )
      )
      
      (ok reward-amount)
    )
  )
)

;; Submit community evaluation
(define-public (submit-community-evaluation
  (protocol-id uint)
  (safety-rating uint)
  (innovation-rating uint)
  (transparency-rating uint)
  (detailed-assessment (string-ascii 500))
  (confidence-level uint)
)
  (let (
    (submission-id (+ (var-get evaluation-counter) u1))
    (evaluator tx-sender)
  )
    ;; Verify evaluator authorization
    (asserts! (is-some (map-get? authorized-evaluators { evaluator: evaluator })) ERR-NOT-AUTHORIZED)
    
    ;; Validate ratings
    (asserts! (and
      (<= safety-rating u100)
      (<= innovation-rating u100)
      (<= transparency-rating u100)
      (<= confidence-level u100)
    ) ERR-INVALID-PARAMETERS)
    
    ;; Record evaluation submission
    (map-set evaluation-submissions
      { submission-id: submission-id }
      {
        protocol-id: protocol-id,
        evaluator: evaluator,
        safety-rating: safety-rating,
        innovation-rating: innovation-rating,
        transparency-rating: transparency-rating,
        detailed-assessment: detailed-assessment,
        confidence-level: confidence-level,
        submitted-at: stacks-block-height
      }
    )
    
    ;; Update evaluation counter
    (var-set evaluation-counter submission-id)
    
    ;; Check if consensus reached
    (let (
      (evaluation (unwrap! (map-get? protocol-evaluations { protocol-id: protocol-id }) ERR-PROTOCOL-NOT-ELIGIBLE))
      (new-evaluator-count (+ (get evaluator-count evaluation) u1))
    )
      (if (>= new-evaluator-count (var-get governance-threshold))
        ;; Update evaluation with consensus
        (map-set protocol-evaluations
          { protocol-id: protocol-id }
          (merge evaluation {
            evaluator-count: new-evaluator-count,
            consensus-reached: true,
            evaluation-status: u1
          })
        )
        ;; Just update evaluator count
        (map-set protocol-evaluations
          { protocol-id: protocol-id }
          (merge evaluation { evaluator-count: new-evaluator-count })
        )
      )
    )
    
    ;; Update evaluator statistics
    (update-evaluator-stats evaluator)
    
    (ok submission-id)
  )
)

;; Authorize evaluator (contract owner only)
(define-public (authorize-evaluator
  (evaluator principal)
  (institution (string-ascii 100))
  (expertise-areas (list 5 (string-ascii 50)))
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set authorized-evaluators
      { evaluator: evaluator }
      {
        institution: institution,
        expertise-areas: expertise-areas,
        evaluation-count: u0,
        accuracy-rating: u100,
        reputation-score: u50,
        authorized-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Register breakthrough innovation
(define-public (register-breakthrough
  (protocol-id uint)
  (innovation-type (string-ascii 50))
  (impact-assessment (string-ascii 400))
  (safety-improvement uint)
  (potential-benefit uint)
)
  (let (
    (innovation-id (+ (var-get evaluation-counter) u1))
    (researcher tx-sender)
  )
    ;; Verify significant innovation thresholds
    (asserts! (and (>= safety-improvement u20) (>= potential-benefit u80)) ERR-MINIMUM-NOT-MET)
    
    ;; Record breakthrough
    (map-set breakthrough-innovations
      { innovation-id: innovation-id }
      {
        protocol-id: protocol-id,
        researcher: researcher,
        innovation-type: innovation-type,
        impact-assessment: impact-assessment,
        safety-improvement: safety-improvement,
        potential-benefit: potential-benefit,
        validation-status: u0,
        reward-multiplier: (if (>= safety-improvement u50) u3 u2),
        recognized-at: stacks-block-height
      }
    )
    
    ;; Update counter
    (var-set evaluation-counter innovation-id)
    
    (ok innovation-id)
  )
)

;; Private Functions

;; Calculate safety component score
(define-private (calculate-safety-score (adverse-rate uint) (severe-count uint) (success-rate uint) (verification uint))
  (let (
    (safety-base (/ (+ (- u100 adverse-rate) success-rate verification) u3))
    (severe-penalty (if (> severe-count u5) u20 (if (> severe-count u2) u10 u0)))
  )
    (if (>= safety-base severe-penalty) (- safety-base severe-penalty) u0)
  )
)

;; Calculate innovation component score
(define-private (calculate-innovation-score (novelty uint) (therapeutic uint) (technical uint))
  (/ (+ novelty therapeutic technical) u3)
)

;; Calculate transparency component score
(define-private (calculate-transparency-score (data-sharing uint) (timeliness uint) (documentation uint))
  (/ (+ data-sharing timeliness documentation) u3)
)

;; Calculate overall weighted score
(define-private (calculate-overall-score (safety uint) (innovation uint) (transparency uint))
  (/ (+ (* safety WEIGHT-SAFETY-SCORE) (* innovation WEIGHT-INNOVATION) (* transparency WEIGHT-TRANSPARENCY)) u65)
)

;; Determine reward tier
(define-private (determine-reward-tier (score uint))
  (if (>= score TIER-PLATINUM) u4
    (if (>= score TIER-GOLD) u3
      (if (>= score TIER-SILVER) u2
        (if (>= score TIER-BRONZE) u1 u0)
      )
    )
  )
)

;; Calculate reward amount based on tier and score
(define-private (calculate-reward-amount (tier uint) (score uint))
  (let (
    (base-reward (if (is-eq tier u4) REWARD-PLATINUM
      (if (is-eq tier u3) REWARD-GOLD
        (if (is-eq tier u2) REWARD-SILVER
          (if (is-eq tier u1) REWARD-BRONZE u0)
        )
      )
    ))
    ;; Bonus for scores above tier minimum
    (score-bonus (if (> score u95) (/ (* base-reward u20) u100) u0))
  )
    (+ base-reward score-bonus)
  )
)

;; Calculate reputation level
(define-private (calculate-reputation-level (total-rewards uint))
  (if (>= total-rewards u500000000) u5      ;; 500+ tokens = Master
    (if (>= total-rewards u100000000) u4    ;; 100+ tokens = Expert  
      (if (>= total-rewards u25000000) u3   ;; 25+ tokens = Advanced
        (if (>= total-rewards u5000000) u2  ;; 5+ tokens = Intermediate
          u1                                 ;; Beginner
        )
      )
    )
  )
)

;; Update evaluator statistics
(define-private (update-evaluator-stats (evaluator principal))
  (let (
    (evaluator-data (unwrap-panic (map-get? authorized-evaluators { evaluator: evaluator })))
  )
    (map-set authorized-evaluators
      { evaluator: evaluator }
      (merge evaluator-data {
        evaluation-count: (+ (get evaluation-count evaluator-data) u1)
      })
    )
  )
)

;; Read-Only Functions

;; Get researcher profile
(define-read-only (get-researcher-profile (researcher principal))
  (map-get? researcher-profiles { researcher: researcher })
)

;; Get protocol evaluation
(define-read-only (get-protocol-evaluation (protocol-id uint))
  (map-get? protocol-evaluations { protocol-id: protocol-id })
)

;; Get reward claim
(define-read-only (get-reward-claim (claim-id uint))
  (map-get? reward-claims { claim-id: claim-id })
)

;; Get token balance
(define-read-only (get-balance (owner principal))
  (ft-get-balance safety-token owner)
)

;; Get total token supply
(define-read-only (get-total-supply)
  (ft-get-supply safety-token)
)

;; Check evaluator authorization
(define-read-only (is-authorized-evaluator (evaluator principal))
  (is-some (map-get? authorized-evaluators { evaluator: evaluator }))
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-rewards-distributed: (var-get total-rewards-distributed),
    total-evaluations: (var-get evaluation-counter),
    current-supply: (ft-get-supply safety-token),
    annual-minted: (var-get annual-minted)
  }
)

;; Get researcher leaderboard data
(define-read-only (get-researcher-stats (researcher principal))
  (match (map-get? researcher-profiles { researcher: researcher })
    profile (some {
      safety-score: (get safety-score profile),
      innovation-score: (get innovation-score profile),
      transparency-score: (get transparency-score profile),
      total-rewards: (get total-rewards profile),
      reputation-level: (get reputation-level profile)
    })
    none
  )
)
