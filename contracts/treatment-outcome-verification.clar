;; Treatment Outcome Verification Contract
;; Tracks therapy effectiveness, long-term health outcomes, and independent verification

;; Constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-TREATMENT-NOT-FOUND (err u201))
(define-constant ERR-OUTCOME-EXISTS (err u202))
(define-constant ERR-INVALID-PARAMETERS (err u203))
(define-constant ERR-VERIFICATION-FAILED (err u204))
(define-constant ERR-INSUFFICIENT-DATA (err u205))
(define-constant ERR-PATIENT-NOT-FOUND (err u206))
(define-constant ERR-TIMELINE-VIOLATION (err u207))

;; Outcome status constants
(define-constant STATUS-RECORDED u0)
(define-constant STATUS-VERIFIED u1)
(define-constant STATUS-DISPUTED u2)
(define-constant STATUS-FINAL u3)

;; Effectiveness levels
(define-constant EFFECTIVENESS-EXCELLENT u4)
(define-constant EFFECTIVENESS-GOOD u3)
(define-constant EFFECTIVENESS-MODERATE u2)
(define-constant EFFECTIVENESS-POOR u1)
(define-constant EFFECTIVENESS-NONE u0)

;; Follow-up timepoints (in blocks)
(define-constant FOLLOWUP-1-WEEK u1008)    ;; ~1 week in blocks
(define-constant FOLLOWUP-1-MONTH u4320)   ;; ~1 month in blocks
(define-constant FOLLOWUP-3-MONTHS u12960) ;; ~3 months in blocks
(define-constant FOLLOWUP-6-MONTHS u25920) ;; ~6 months in blocks
(define-constant FOLLOWUP-1-YEAR u51840)   ;; ~1 year in blocks

;; Data Variables
(define-data-var contract-owner principal tx-sender)
(define-data-var outcome-counter uint u0)
(define-data-var verification-counter uint u0)
(define-data-var total-verifications uint u0)

;; Data Maps

;; Primary outcome records
(define-map treatment-outcomes
  { outcome-id: uint }
  {
    treatment-id: uint,
    patient-id: uint,
    protocol-id: uint,
    physician: principal,
    outcome-date: uint,
    effectiveness-score: uint,
    biomarker-changes: (string-ascii 300),
    clinical-improvements: (string-ascii 300),
    quality-of-life-score: uint,
    adverse-events: (list 5 (string-ascii 100)),
    follow-up-required: bool,
    next-assessment: uint,
    status: uint,
    created-at: uint
  }
)

;; Long-term follow-up tracking
(define-map followup-assessments
  { assessment-id: uint }
  {
    outcome-id: uint,
    patient-id: uint,
    assessment-type: (string-ascii 50),
    timepoint: uint,
    effectiveness-change: int,
    new-symptoms: (list 3 (string-ascii 100)),
    biomarker-values: (string-ascii 200),
    physician-notes: (string-ascii 400),
    patient-reported: (string-ascii 200),
    durability-score: uint,
    created-at: uint
  }
)

;; Independent verification records
(define-map outcome-verifications
  { verification-id: uint }
  {
    outcome-id: uint,
    verifier: principal,
    verification-type: (string-ascii 30),
    data-reviewed: (string-ascii 200),
    findings: (string-ascii 400),
    confidence-score: uint,
    discrepancies: (string-ascii 300),
    verified: bool,
    verification-date: uint,
    created-at: uint
  }
)

;; Aggregate outcome statistics
(define-map protocol-outcomes
  { protocol-id: uint }
  {
    total-treatments: uint,
    successful-outcomes: uint,
    average-effectiveness: uint,
    adverse-event-rate: uint,
    long-term-success-rate: uint,
    verification-rate: uint,
    last-updated: uint
  }
)

;; Authorized verifiers registry
(define-map authorized-verifiers
  { verifier: principal }
  {
    institution: (string-ascii 100),
    expertise: (string-ascii 100),
    verification-count: uint,
    accuracy-rating: uint,
    authorized-at: uint
  }
)

;; Patient outcome summaries (privacy-protected)
(define-map patient-outcome-summaries
  { patient-id: uint }
  {
    total-treatments: uint,
    current-status: (string-ascii 50),
    overall-improvement: uint,
    last-assessment: uint,
    follow-up-compliance: uint,
    anonymized-summary: (string-ascii 300)
  }
)

;; Public Functions

;; Record treatment outcome
(define-public (record-outcome
  (treatment-id uint)
  (patient-id uint)
  (protocol-id uint)
  (effectiveness-score uint)
  (biomarker-changes (string-ascii 300))
  (clinical-improvements (string-ascii 300))
  (quality-of-life-score uint)
  (adverse-events (list 5 (string-ascii 100)))
)
  (let (
    (outcome-id (+ (var-get outcome-counter) u1))
    (physician tx-sender)
  )
    ;; Validate parameters
    (asserts! (and (<= effectiveness-score u4) (<= quality-of-life-score u10)) ERR-INVALID-PARAMETERS)
    
    ;; Record outcome
    (map-set treatment-outcomes
      { outcome-id: outcome-id }
      {
        treatment-id: treatment-id,
        patient-id: patient-id,
        protocol-id: protocol-id,
        physician: physician,
        outcome-date: stacks-block-height,
        effectiveness-score: effectiveness-score,
        biomarker-changes: biomarker-changes,
        clinical-improvements: clinical-improvements,
        quality-of-life-score: quality-of-life-score,
        adverse-events: adverse-events,
        follow-up-required: true,
        next-assessment: (+ stacks-block-height FOLLOWUP-1-MONTH),
        status: STATUS-RECORDED,
        created-at: stacks-block-height
      }
    )
    
    ;; Update counters
    (var-set outcome-counter outcome-id)
    
    ;; Update protocol statistics
    (update-protocol-stats protocol-id effectiveness-score (len adverse-events))
    
    ;; Update patient summary
    (update-patient-summary patient-id effectiveness-score)
    
    (ok outcome-id)
  )
)

;; Record follow-up assessment
(define-public (record-followup
  (outcome-id uint)
  (assessment-type (string-ascii 50))
  (effectiveness-change int)
  (new-symptoms (list 3 (string-ascii 100)))
  (biomarker-values (string-ascii 200))
  (physician-notes (string-ascii 400))
  (patient-reported (string-ascii 200))
  (durability-score uint)
)
  (let (
    (assessment-id (+ (var-get outcome-counter) u1))
    (outcome-data (unwrap! (map-get? treatment-outcomes { outcome-id: outcome-id }) ERR-TREATMENT-NOT-FOUND))
  )
    ;; Validate parameters
    (asserts! (and (<= durability-score u10) (>= effectiveness-change -4) (<= effectiveness-change 4)) ERR-INVALID-PARAMETERS)
    
    ;; Record follow-up
    (map-set followup-assessments
      { assessment-id: assessment-id }
      {
        outcome-id: outcome-id,
        patient-id: (get patient-id outcome-data),
        assessment-type: assessment-type,
        timepoint: stacks-block-height,
        effectiveness-change: effectiveness-change,
        new-symptoms: new-symptoms,
        biomarker-values: biomarker-values,
        physician-notes: physician-notes,
        patient-reported: patient-reported,
        durability-score: durability-score,
        created-at: stacks-block-height
      }
    )
    
    ;; Update next assessment date
    (map-set treatment-outcomes
      { outcome-id: outcome-id }
      (merge outcome-data {
        next-assessment: (+ stacks-block-height FOLLOWUP-3-MONTHS)
      })
    )
    
    (ok assessment-id)
  )
)

;; Submit independent verification
(define-public (submit-verification
  (outcome-id uint)
  (verification-type (string-ascii 30))
  (data-reviewed (string-ascii 200))
  (findings (string-ascii 400))
  (confidence-score uint)
  (discrepancies (string-ascii 300))
  (verified bool)
)
  (let (
    (verification-id (+ (var-get verification-counter) u1))
    (verifier tx-sender)
    (outcome-data (unwrap! (map-get? treatment-outcomes { outcome-id: outcome-id }) ERR-TREATMENT-NOT-FOUND))
  )
    ;; Verify verifier authorization
    (asserts! (is-some (map-get? authorized-verifiers { verifier: verifier })) ERR-NOT-AUTHORIZED)
    
    ;; Validate parameters
    (asserts! (<= confidence-score u100) ERR-INVALID-PARAMETERS)
    
    ;; Record verification
    (map-set outcome-verifications
      { verification-id: verification-id }
      {
        outcome-id: outcome-id,
        verifier: verifier,
        verification-type: verification-type,
        data-reviewed: data-reviewed,
        findings: findings,
        confidence-score: confidence-score,
        discrepancies: discrepancies,
        verified: verified,
        verification-date: stacks-block-height,
        created-at: stacks-block-height
      }
    )
    
    ;; Update verification counter
    (var-set verification-counter verification-id)
    (var-set total-verifications (+ (var-get total-verifications) u1))
    
    ;; Update outcome status if verified
    (if verified
      (map-set treatment-outcomes
        { outcome-id: outcome-id }
        (merge outcome-data { status: STATUS-VERIFIED })
      )
      (map-set treatment-outcomes
        { outcome-id: outcome-id }
        (merge outcome-data { status: STATUS-DISPUTED })
      )
    )
    
    ;; Update verifier statistics
    (update-verifier-stats verifier)
    
    (ok verification-id)
  )
)

;; Authorize verifier (contract owner only)
(define-public (authorize-verifier
  (verifier principal)
  (institution (string-ascii 100))
  (expertise (string-ascii 100))
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set authorized-verifiers
      { verifier: verifier }
      {
        institution: institution,
        expertise: expertise,
        verification-count: u0,
        accuracy-rating: u100,
        authorized-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Finalize outcome assessment
(define-public (finalize-outcome (outcome-id uint))
  (let (
    (outcome-data (unwrap! (map-get? treatment-outcomes { outcome-id: outcome-id }) ERR-TREATMENT-NOT-FOUND))
  )
    ;; Only physician or contract owner can finalize
    (asserts! (or
      (is-eq tx-sender (get physician outcome-data))
      (is-eq tx-sender (var-get contract-owner))
    ) ERR-NOT-AUTHORIZED)
    
    ;; Update status to final
    (map-set treatment-outcomes
      { outcome-id: outcome-id }
      (merge outcome-data { status: STATUS-FINAL })
    )
    
    (ok true)
  )
)

;; Private Functions

;; Update protocol outcome statistics
(define-private (update-protocol-stats (protocol-id uint) (effectiveness uint) (adverse-count uint))
  (let (
    (current-stats (default-to 
      { total-treatments: u0, successful-outcomes: u0, average-effectiveness: u0, 
        adverse-event-rate: u0, long-term-success-rate: u0, verification-rate: u0, last-updated: u0 }
      (map-get? protocol-outcomes { protocol-id: protocol-id })
    ))
    (new-total (+ (get total-treatments current-stats) u1))
    (new-successful (if (>= effectiveness u2) (+ (get successful-outcomes current-stats) u1) (get successful-outcomes current-stats)))
  )
    (map-set protocol-outcomes
      { protocol-id: protocol-id }
      {
        total-treatments: new-total,
        successful-outcomes: new-successful,
        average-effectiveness: (/ (+ (* (get average-effectiveness current-stats) (get total-treatments current-stats)) effectiveness) new-total),
        adverse-event-rate: (if (> adverse-count u0) (+ (get adverse-event-rate current-stats) u1) (get adverse-event-rate current-stats)),
        long-term-success-rate: (get long-term-success-rate current-stats),
        verification-rate: (get verification-rate current-stats),
        last-updated: stacks-block-height
      }
    )
  )
)

;; Update patient outcome summary
(define-private (update-patient-summary (patient-id uint) (effectiveness uint))
  (let (
    (current-summary (default-to
      { total-treatments: u0, current-status: "active", overall-improvement: u0,
        last-assessment: u0, follow-up-compliance: u100, anonymized-summary: "" }
      (map-get? patient-outcome-summaries { patient-id: patient-id })
    ))
    (new-total (+ (get total-treatments current-summary) u1))
  )
    (map-set patient-outcome-summaries
      { patient-id: patient-id }
      {
        total-treatments: new-total,
        current-status: "active",
        overall-improvement: (/ (+ (* (get overall-improvement current-summary) (get total-treatments current-summary)) effectiveness) new-total),
        last-assessment: stacks-block-height,
        follow-up-compliance: (get follow-up-compliance current-summary),
        anonymized-summary: (get anonymized-summary current-summary)
      }
    )
  )
)

;; Update verifier statistics
(define-private (update-verifier-stats (verifier principal))
  (let (
    (verifier-data (unwrap-panic (map-get? authorized-verifiers { verifier: verifier })))
  )
    (map-set authorized-verifiers
      { verifier: verifier }
      (merge verifier-data {
        verification-count: (+ (get verification-count verifier-data) u1)
      })
    )
  )
)

;; Read-Only Functions

;; Get treatment outcome
(define-read-only (get-outcome (outcome-id uint))
  (map-get? treatment-outcomes { outcome-id: outcome-id })
)

;; Get follow-up assessment
(define-read-only (get-followup (assessment-id uint))
  (map-get? followup-assessments { assessment-id: assessment-id })
)

;; Get verification record
(define-read-only (get-verification (verification-id uint))
  (map-get? outcome-verifications { verification-id: verification-id })
)

;; Get protocol outcome statistics
(define-read-only (get-protocol-outcomes (protocol-id uint))
  (map-get? protocol-outcomes { protocol-id: protocol-id })
)

;; Get patient outcome summary
(define-read-only (get-patient-summary (patient-id uint))
  (map-get? patient-outcome-summaries { patient-id: patient-id })
)

;; Check if verifier is authorized
(define-read-only (is-authorized-verifier (verifier principal))
  (is-some (map-get? authorized-verifiers { verifier: verifier }))
)

;; Get overall system statistics
(define-read-only (get-system-stats)
  {
    total-outcomes: (var-get outcome-counter),
    total-verifications: (var-get total-verifications),
    verification-rate: (if (> (var-get outcome-counter) u0)
      (/ (* (var-get total-verifications) u100) (var-get outcome-counter))
      u0
    )
  }
)
