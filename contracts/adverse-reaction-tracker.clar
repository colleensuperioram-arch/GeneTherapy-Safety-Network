;; Adverse Reaction Tracker Contract
;; Real-time adverse event reporting, severity classification, and safety signal detection

;; Constants
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-REACTION-NOT-FOUND (err u301))
(define-constant ERR-INVALID-SEVERITY (err u302))
(define-constant ERR-INVALID-PARAMETERS (err u303))
(define-constant ERR-DUPLICATE-REPORT (err u304))
(define-constant ERR-PATIENT-NOT-FOUND (err u305))
(define-constant ERR-TIMELINE-ERROR (err u306))
(define-constant ERR-INSUFFICIENT-DATA (err u307))

;; Severity levels
(define-constant SEVERITY-MILD u1)
(define-constant SEVERITY-MODERATE u2)
(define-constant SEVERITY-SEVERE u3)
(define-constant SEVERITY-LIFE-THREATENING u4)
(define-constant SEVERITY-FATAL u5)

;; Reaction status
(define-constant STATUS-REPORTED u0)
(define-constant STATUS-INVESTIGATED u1)
(define-constant STATUS-CONFIRMED u2)
(define-constant STATUS-DISMISSED u3)
(define-constant STATUS-FOLLOW-UP-REQUIRED u4)

;; Causality assessment
(define-constant CAUSALITY-UNRELATED u0)
(define-constant CAUSALITY-UNLIKELY u1)
(define-constant CAUSALITY-POSSIBLE u2)
(define-constant CAUSALITY-PROBABLE u3)
(define-constant CAUSALITY-DEFINITE u4)

;; Alert thresholds
(define-constant ALERT-THRESHOLD-SEVERE u3)      ;; 3 severe reactions triggers alert
(define-constant ALERT-THRESHOLD-MODERATE u10)   ;; 10 moderate reactions triggers alert
(define-constant ALERT-THRESHOLD-RATE u20)       ;; 20% reaction rate triggers alert

;; Data Variables
(define-data-var contract-owner principal tx-sender)
(define-data-var reaction-counter uint u0)
(define-data-var investigation-counter uint u0)
(define-data-var alert-counter uint u0)
(define-data-var total-safety-signals uint u0)

;; Data Maps

;; Primary adverse reaction reports
(define-map adverse-reactions
  { reaction-id: uint }
  {
    patient-id: uint,
    protocol-id: uint,
    treatment-id: uint,
    reporter: principal,
    reaction-type: (string-ascii 100),
    description: (string-ascii 500),
    severity: uint,
    onset-time: uint,
    duration: uint,
    outcome: (string-ascii 100),
    medical-intervention: bool,
    hospitalization: bool,
    disability: bool,
    causality-assessment: uint,
    status: uint,
    reported-at: uint,
    last-updated: uint
  }
)

;; Safety signal investigations
(define-map safety-investigations
  { investigation-id: uint }
  {
    protocol-id: uint,
    trigger-type: (string-ascii 50),
    reaction-count: uint,
    severity-distribution: (list 5 uint),
    investigator: principal,
    findings: (string-ascii 600),
    recommendations: (string-ascii 400),
    risk-assessment: uint,
    action-required: bool,
    investigation-status: uint,
    started-at: uint,
    completed-at: uint
  }
)

;; Safety alerts and warnings
(define-map safety-alerts
  { alert-id: uint }
  {
    protocol-id: uint,
    alert-type: (string-ascii 50),
    severity-level: uint,
    reaction-pattern: (string-ascii 200),
    affected-patients: uint,
    risk-level: uint,
    mitigation-measures: (string-ascii 400),
    regulatory-notification: bool,
    alert-status: uint,
    created-at: uint,
    resolved-at: uint
  }
)

;; Protocol safety profiles
(define-map protocol-safety-profiles
  { protocol-id: uint }
  {
    total-participants: uint,
    total-reactions: uint,
    severe-reactions: uint,
    reaction-rate: uint,
    most-common-reactions: (list 5 (string-ascii 100)),
    safety-score: uint,
    risk-level: uint,
    last-alert: uint,
    monitoring-enhanced: bool,
    last-updated: uint
  }
)

;; Patient reaction histories
(define-map patient-reaction-histories
  { patient-id: uint }
  {
    total-reactions: uint,
    severe-reactions: uint,
    current-reactions: (list 10 uint),
    reaction-patterns: (string-ascii 200),
    risk-factors: (string-ascii 200),
    monitoring-status: uint,
    last-reaction: uint
  }
)

;; Reaction type classifications
(define-map reaction-classifications
  { classification-id: uint }
  {
    reaction-type: (string-ascii 100),
    category: (string-ascii 50),
    typical-severity: uint,
    frequency: uint,
    mechanism: (string-ascii 200),
    risk-factors: (string-ascii 200),
    management: (string-ascii 300)
  }
)

;; Authorized safety monitors
(define-map authorized-safety-monitors
  { monitor: principal }
  {
    institution: (string-ascii 100),
    expertise: (string-ascii 100),
    clearance-level: uint,
    protocols-monitored: (list 20 uint),
    investigations-conducted: uint,
    alerts-issued: uint,
    authorized-at: uint
  }
)

;; Public Functions

;; Report adverse reaction
(define-public (report-adverse-reaction
  (patient-id uint)
  (protocol-id uint)
  (treatment-id uint)
  (reaction-type (string-ascii 100))
  (description (string-ascii 500))
  (severity uint)
  (onset-time uint)
  (duration uint)
  (outcome (string-ascii 100))
  (medical-intervention bool)
  (hospitalization bool)
  (disability bool)
)
  (let (
    (reaction-id (+ (var-get reaction-counter) u1))
    (reporter tx-sender)
  )
    ;; Validate parameters
    (asserts! (and (<= severity u5) (> severity u0)) ERR-INVALID-SEVERITY)
    (asserts! (and (> onset-time u0) (> duration u0)) ERR-INVALID-PARAMETERS)
    
    ;; Record adverse reaction
    (map-set adverse-reactions
      { reaction-id: reaction-id }
      {
        patient-id: patient-id,
        protocol-id: protocol-id,
        treatment-id: treatment-id,
        reporter: reporter,
        reaction-type: reaction-type,
        description: description,
        severity: severity,
        onset-time: onset-time,
        duration: duration,
        outcome: outcome,
        medical-intervention: medical-intervention,
        hospitalization: hospitalization,
        disability: disability,
        causality-assessment: CAUSALITY-POSSIBLE,
        status: STATUS-REPORTED,
        reported-at: stacks-block-height,
        last-updated: stacks-block-height
      }
    )
    
    ;; Update counter
    (var-set reaction-counter reaction-id)
    
    ;; Update protocol safety profile
    (update-protocol-safety-profile protocol-id severity reaction-type)
    
    ;; Update patient reaction history
    (update-patient-reaction-history patient-id reaction-id severity)
    
    ;; Check for safety signals
    (check-safety-signals protocol-id)
    
    (ok reaction-id)
  )
)

;; Update causality assessment (authorized personnel only)
(define-public (update-causality-assessment
  (reaction-id uint)
  (causality uint)
  (assessment-notes (string-ascii 300))
)
  (let (
    (reaction-data (unwrap! (map-get? adverse-reactions { reaction-id: reaction-id }) ERR-REACTION-NOT-FOUND))
  )
    ;; Verify authorization
    (asserts! (is-some (map-get? authorized-safety-monitors { monitor: tx-sender })) ERR-NOT-AUTHORIZED)
    
    ;; Validate causality level
    (asserts! (<= causality u4) ERR-INVALID-PARAMETERS)
    
    ;; Update reaction record
    (map-set adverse-reactions
      { reaction-id: reaction-id }
      (merge reaction-data {
        causality-assessment: causality,
        status: STATUS-INVESTIGATED,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Initiate safety investigation
(define-public (initiate-safety-investigation
  (protocol-id uint)
  (trigger-type (string-ascii 50))
  (findings (string-ascii 600))
  (recommendations (string-ascii 400))
  (risk-assessment uint)
)
  (let (
    (investigation-id (+ (var-get investigation-counter) u1))
    (investigator tx-sender)
    (safety-profile (unwrap! (map-get? protocol-safety-profiles { protocol-id: protocol-id }) ERR-INVALID-PARAMETERS))
  )
    ;; Verify authorization
    (asserts! (is-some (map-get? authorized-safety-monitors { monitor: investigator })) ERR-NOT-AUTHORIZED)
    
    ;; Create investigation record
    (map-set safety-investigations
      { investigation-id: investigation-id }
      {
        protocol-id: protocol-id,
        trigger-type: trigger-type,
        reaction-count: (get total-reactions safety-profile),
        severity-distribution: (list u0 u0 u0 u0 u0),
        investigator: investigator,
        findings: findings,
        recommendations: recommendations,
        risk-assessment: risk-assessment,
        action-required: (>= risk-assessment u3),
        investigation-status: u0,
        started-at: stacks-block-height,
        completed-at: u0
      }
    )
    
    ;; Update counter
    (var-set investigation-counter investigation-id)
    
    ;; Update safety signals counter
    (var-set total-safety-signals (+ (var-get total-safety-signals) u1))
    
    (ok investigation-id)
  )
)

;; Issue safety alert
(define-public (issue-safety-alert
  (protocol-id uint)
  (alert-type (string-ascii 50))
  (severity-level uint)
  (reaction-pattern (string-ascii 200))
  (affected-patients uint)
  (risk-level uint)
  (mitigation-measures (string-ascii 400))
  (regulatory-notification bool)
)
  (let (
    (alert-id (+ (var-get alert-counter) u1))
  )
    ;; Verify authorization
    (asserts! (is-some (map-get? authorized-safety-monitors { monitor: tx-sender })) ERR-NOT-AUTHORIZED)
    
    ;; Validate parameters
    (asserts! (and (<= severity-level u5) (<= risk-level u5)) ERR-INVALID-PARAMETERS)
    
    ;; Create alert record
    (map-set safety-alerts
      { alert-id: alert-id }
      {
        protocol-id: protocol-id,
        alert-type: alert-type,
        severity-level: severity-level,
        reaction-pattern: reaction-pattern,
        affected-patients: affected-patients,
        risk-level: risk-level,
        mitigation-measures: mitigation-measures,
        regulatory-notification: regulatory-notification,
        alert-status: u0,
        created-at: stacks-block-height,
        resolved-at: u0
      }
    )
    
    ;; Update counter
    (var-set alert-counter alert-id)
    
    ;; Update protocol safety profile with alert
    (let (
      (safety-profile (unwrap! (map-get? protocol-safety-profiles { protocol-id: protocol-id }) ERR-INVALID-PARAMETERS))
    )
      (map-set protocol-safety-profiles
        { protocol-id: protocol-id }
        (merge safety-profile {
          last-alert: stacks-block-height,
          monitoring-enhanced: true,
          risk-level: risk-level
        })
      )
    )
    
    (ok alert-id)
  )
)

;; Authorize safety monitor (contract owner only)
(define-public (authorize-safety-monitor
  (monitor principal)
  (institution (string-ascii 100))
  (expertise (string-ascii 100))
  (clearance-level uint)
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set authorized-safety-monitors
      { monitor: monitor }
      {
        institution: institution,
        expertise: expertise,
        clearance-level: clearance-level,
        protocols-monitored: (list),
        investigations-conducted: u0,
        alerts-issued: u0,
        authorized-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Resolve safety alert
(define-public (resolve-safety-alert (alert-id uint) (resolution-notes (string-ascii 300)))
  (let (
    (alert-data (unwrap! (map-get? safety-alerts { alert-id: alert-id }) ERR-REACTION-NOT-FOUND))
  )
    ;; Verify authorization
    (asserts! (is-some (map-get? authorized-safety-monitors { monitor: tx-sender })) ERR-NOT-AUTHORIZED)
    
    ;; Update alert status
    (map-set safety-alerts
      { alert-id: alert-id }
      (merge alert-data {
        alert-status: u1,
        resolved-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Private Functions

;; Update protocol safety profile
(define-private (update-protocol-safety-profile (protocol-id uint) (severity uint) (reaction-type (string-ascii 100)))
  (let (
    (current-profile (default-to
      { total-participants: u0, total-reactions: u0, severe-reactions: u0, reaction-rate: u0,
        most-common-reactions: (list), safety-score: u100, risk-level: u1, last-alert: u0,
        monitoring-enhanced: false, last-updated: u0 }
      (map-get? protocol-safety-profiles { protocol-id: protocol-id })
    ))
    (new-total-reactions (+ (get total-reactions current-profile) u1))
    (new-severe-reactions (if (>= severity u3) (+ (get severe-reactions current-profile) u1) (get severe-reactions current-profile)))
  )
    (map-set protocol-safety-profiles
      { protocol-id: protocol-id }
      (merge current-profile {
        total-reactions: new-total-reactions,
        severe-reactions: new-severe-reactions,
        reaction-rate: (if (> (get total-participants current-profile) u0)
          (/ (* new-total-reactions u100) (get total-participants current-profile))
          u0
        ),
        safety-score: (if (>= severity u4) (- (get safety-score current-profile) u10) (get safety-score current-profile)),
        risk-level: (if (>= severity u4) u4 (if (>= severity u3) u3 (get risk-level current-profile))),
        last-updated: stacks-block-height
      })
    )
  )
)

;; Update patient reaction history
(define-private (update-patient-reaction-history (patient-id uint) (reaction-id uint) (severity uint))
  (let (
    (current-history (default-to
      { total-reactions: u0, severe-reactions: u0, current-reactions: (list),
        reaction-patterns: "", risk-factors: "", monitoring-status: u0, last-reaction: u0 }
      (map-get? patient-reaction-histories { patient-id: patient-id })
    ))
    (new-total (+ (get total-reactions current-history) u1))
    (new-severe (if (>= severity u3) (+ (get severe-reactions current-history) u1) (get severe-reactions current-history)))
    (new-reactions (as-max-len? (append (get current-reactions current-history) reaction-id) u10))
  )
    (match new-reactions
      new-list (begin
        (map-set patient-reaction-histories
          { patient-id: patient-id }
          (merge current-history {
            total-reactions: new-total,
            severe-reactions: new-severe,
            current-reactions: new-list,
            monitoring-status: (if (>= severity u3) u2 (get monitoring-status current-history)),
            last-reaction: stacks-block-height
          })
        )
        true
      )
      (begin
        (map-set patient-reaction-histories
          { patient-id: patient-id }
          (merge current-history {
            total-reactions: new-total,
            severe-reactions: new-severe,
            monitoring-status: (if (>= severity u3) u2 (get monitoring-status current-history)),
            last-reaction: stacks-block-height
          })
        )
        true
      )
    )
  )
)

;; Check for safety signals
(define-private (check-safety-signals (protocol-id uint))
  (match (map-get? protocol-safety-profiles { protocol-id: protocol-id })
    safety-profile (begin
      ;; Check if severe reaction threshold exceeded
      (if (>= (get severe-reactions safety-profile) ALERT-THRESHOLD-SEVERE)
        (var-set total-safety-signals (+ (var-get total-safety-signals) u1))
        true
      )
      ;; Check if reaction rate threshold exceeded
      (if (>= (get reaction-rate safety-profile) ALERT-THRESHOLD-RATE)
        (var-set total-safety-signals (+ (var-get total-safety-signals) u1))
        true
      )
      true
    )
    true
  )
)

;; Read-Only Functions

;; Get adverse reaction record
(define-read-only (get-adverse-reaction (reaction-id uint))
  (map-get? adverse-reactions { reaction-id: reaction-id })
)

;; Get safety investigation
(define-read-only (get-safety-investigation (investigation-id uint))
  (map-get? safety-investigations { investigation-id: investigation-id })
)

;; Get safety alert
(define-read-only (get-safety-alert (alert-id uint))
  (map-get? safety-alerts { alert-id: alert-id })
)

;; Get protocol safety profile
(define-read-only (get-protocol-safety-profile (protocol-id uint))
  (map-get? protocol-safety-profiles { protocol-id: protocol-id })
)

;; Get patient reaction history
(define-read-only (get-patient-reaction-history (patient-id uint))
  (map-get? patient-reaction-histories { patient-id: patient-id })
)

;; Check if safety monitor is authorized
(define-read-only (is-authorized-safety-monitor (monitor principal))
  (is-some (map-get? authorized-safety-monitors { monitor: monitor }))
)

;; Get overall safety statistics
(define-read-only (get-safety-stats)
  {
    total-reactions: (var-get reaction-counter),
    total-investigations: (var-get investigation-counter),
    total-alerts: (var-get alert-counter),
    total-safety-signals: (var-get total-safety-signals)
  }
)

;; Get protocol safety summary
(define-read-only (get-protocol-safety-summary (protocol-id uint))
  (match (map-get? protocol-safety-profiles { protocol-id: protocol-id })
    profile (some {
      reaction-rate: (get reaction-rate profile),
      safety-score: (get safety-score profile),
      risk-level: (get risk-level profile),
      monitoring-enhanced: (get monitoring-enhanced profile)
    })
    none
  )
)
