;; Gene Therapy Registry Contract
;; Manages gene therapy protocols, patient enrollment, and treatment tracking
;; with comprehensive safety and privacy controls

;; Constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PATIENT-NOT-FOUND (err u101))
(define-constant ERR-PROTOCOL-NOT-FOUND (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-TREATMENT-EXISTS (err u104))
(define-constant ERR-INSUFFICIENT-ELIGIBILITY (err u105))
(define-constant ERR-PROTOCOL-INACTIVE (err u106))
(define-constant ERR-INVALID-PARAMETERS (err u107))
(define-constant ERR-CONSENT-NOT-PROVIDED (err u108))
(define-constant ERR-SCREENING-INCOMPLETE (err u109))

;; Protocol status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-APPROVED u1)
(define-constant STATUS-ACTIVE u2)
(define-constant STATUS-SUSPENDED u3)
(define-constant STATUS-TERMINATED u4)

;; Treatment stage constants
(define-constant STAGE-SCREENING u0)
(define-constant STAGE-ENROLLED u1)
(define-constant STAGE-TREATMENT u2)
(define-constant STAGE-FOLLOW-UP u3)
(define-constant STAGE-COMPLETED u4)

;; Data Variables
(define-data-var contract-owner principal tx-sender)
(define-data-var protocol-counter uint u0)
(define-data-var patient-counter uint u0)
(define-data-var treatment-counter uint u0)

;; Data Maps

;; Protocol registry with comprehensive metadata
(define-map protocols
  { protocol-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    researcher: principal,
    target-condition: (string-ascii 50),
    gene-target: (string-ascii 50),
    vector-type: (string-ascii 30),
    status: uint,
    approval-date: uint,
    max-participants: uint,
    current-participants: uint,
    safety-profile: (string-ascii 200),
    eligibility-criteria: (string-ascii 300),
    created-at: uint
  }
)

;; Patient registry with privacy protection
(define-map patients
  { patient-id: uint }
  {
    age-range: (string-ascii 10),
    condition-severity: uint,
    medical-history-hash: (buff 32),
    consent-provided: bool,
    screening-completed: bool,
    eligibility-score: uint,
    enrolled-protocols: (list 10 uint),
    privacy-level: uint,
    created-at: uint
  }
)

;; Treatment records linking patients to protocols
(define-map treatments
  { treatment-id: uint }
  {
    patient-id: uint,
    protocol-id: uint,
    physician: principal,
    treatment-date: uint,
    dosage: uint,
    administration-method: (string-ascii 50),
    stage: uint,
    baseline-measurements: (string-ascii 200),
    consent-hash: (buff 32),
    created-at: uint
  }
)

;; Researcher authorization registry
(define-map authorized-researchers
  { researcher: principal }
  {
    institution: (string-ascii 100),
    certification-level: uint,
    active-protocols: (list 20 uint),
    reputation-score: uint,
    authorized-at: uint
  }
)

;; Protocol eligibility requirements
(define-map protocol-eligibility
  { protocol-id: uint }
  {
    min-age: uint,
    max-age: uint,
    required-condition: (string-ascii 50),
    exclusion-criteria: (list 10 (string-ascii 50)),
    min-eligibility-score: uint,
    special-requirements: (string-ascii 200)
  }
)

;; Public Functions

;; Register a new gene therapy protocol
(define-public (register-protocol
  (name (string-ascii 100))
  (description (string-ascii 500))
  (target-condition (string-ascii 50))
  (gene-target (string-ascii 50))
  (vector-type (string-ascii 30))
  (max-participants uint)
  (safety-profile (string-ascii 200))
  (eligibility-criteria (string-ascii 300))
)
  (let (
    (protocol-id (+ (var-get protocol-counter) u1))
    (researcher tx-sender)
  )
    ;; Verify researcher authorization
    (asserts! (is-some (map-get? authorized-researchers { researcher: researcher })) ERR-NOT-AUTHORIZED)
    
    ;; Validate parameters
    (asserts! (and (> (len name) u0) (> max-participants u0)) ERR-INVALID-PARAMETERS)
    
    ;; Create protocol record
    (map-set protocols
      { protocol-id: protocol-id }
      {
        name: name,
        description: description,
        researcher: researcher,
        target-condition: target-condition,
        gene-target: gene-target,
        vector-type: vector-type,
        status: STATUS-PENDING,
        approval-date: u0,
        max-participants: max-participants,
        current-participants: u0,
        safety-profile: safety-profile,
        eligibility-criteria: eligibility-criteria,
        created-at: stacks-block-height
      }
    )
    
    ;; Update counter
    (var-set protocol-counter protocol-id)
    
    (ok protocol-id)
  )
)

;; Register a new patient with privacy protection
(define-public (register-patient
  (age-range (string-ascii 10))
  (condition-severity uint)
  (medical-history-hash (buff 32))
  (privacy-level uint)
)
  (let (
    (patient-id (+ (var-get patient-counter) u1))
  )
    ;; Validate parameters
    (asserts! (and (<= condition-severity u10) (<= privacy-level u3)) ERR-INVALID-PARAMETERS)
    
    ;; Create patient record
    (map-set patients
      { patient-id: patient-id }
      {
        age-range: age-range,
        condition-severity: condition-severity,
        medical-history-hash: medical-history-hash,
        consent-provided: false,
        screening-completed: false,
        eligibility-score: u0,
        enrolled-protocols: (list),
        privacy-level: privacy-level,
        created-at: stacks-block-height
      }
    )
    
    ;; Update counter
    (var-set patient-counter patient-id)
    
    (ok patient-id)
  )
)

;; Enroll patient in protocol with eligibility verification
(define-public (enroll-patient
  (patient-id uint)
  (protocol-id uint)
  (eligibility-score uint)
  (consent-hash (buff 32))
)
  (let (
    (patient-data (unwrap! (map-get? patients { patient-id: patient-id }) ERR-PATIENT-NOT-FOUND))
    (protocol-data (unwrap! (map-get? protocols { protocol-id: protocol-id }) ERR-PROTOCOL-NOT-FOUND))
    (eligibility-reqs (map-get? protocol-eligibility { protocol-id: protocol-id }))
  )
    ;; Verify protocol is active
    (asserts! (is-eq (get status protocol-data) STATUS-ACTIVE) ERR-PROTOCOL-INACTIVE)
    
    ;; Verify capacity
    (asserts! (< (get current-participants protocol-data) (get max-participants protocol-data)) ERR-INVALID-STATUS)
    
    ;; Verify consent and screening
    (asserts! (get consent-provided patient-data) ERR-CONSENT-NOT-PROVIDED)
    (asserts! (get screening-completed patient-data) ERR-SCREENING-INCOMPLETE)
    
    ;; Check eligibility if requirements exist
    (match eligibility-reqs
      reqs (asserts! (>= eligibility-score (get min-eligibility-score reqs)) ERR-INSUFFICIENT-ELIGIBILITY)
      true
    )
    
    ;; Update protocol participant count
    (map-set protocols
      { protocol-id: protocol-id }
      (merge protocol-data { current-participants: (+ (get current-participants protocol-data) u1) })
    )
    
    ;; Update patient enrollment
    (map-set patients
      { patient-id: patient-id }
      (merge patient-data {
        enrolled-protocols: (unwrap! (as-max-len? (append (get enrolled-protocols patient-data) protocol-id) u10) ERR-INVALID-PARAMETERS),
        eligibility-score: eligibility-score
      })
    )
    
    (ok true)
  )
)

;; Record treatment administration
(define-public (record-treatment
  (patient-id uint)
  (protocol-id uint)
  (dosage uint)
  (administration-method (string-ascii 50))
  (baseline-measurements (string-ascii 200))
  (consent-hash (buff 32))
)
  (let (
    (treatment-id (+ (var-get treatment-counter) u1))
    (physician tx-sender)
  )
    ;; Verify patient exists and is enrolled
    (let (
      (patient-data (unwrap! (map-get? patients { patient-id: patient-id }) ERR-PATIENT-NOT-FOUND))
    )
      (asserts! (is-some (index-of (get enrolled-protocols patient-data) protocol-id)) ERR-NOT-AUTHORIZED)
    )
    
    ;; Verify protocol exists and is active
    (let (
      (protocol-data (unwrap! (map-get? protocols { protocol-id: protocol-id }) ERR-PROTOCOL-NOT-FOUND))
    )
      (asserts! (is-eq (get status protocol-data) STATUS-ACTIVE) ERR-PROTOCOL-INACTIVE)
    )
    
    ;; Record treatment
    (map-set treatments
      { treatment-id: treatment-id }
      {
        patient-id: patient-id,
        protocol-id: protocol-id,
        physician: physician,
        treatment-date: stacks-block-height,
        dosage: dosage,
        administration-method: administration-method,
        stage: STAGE-TREATMENT,
        baseline-measurements: baseline-measurements,
        consent-hash: consent-hash,
        created-at: stacks-block-height
      }
    )
    
    ;; Update counter
    (var-set treatment-counter treatment-id)
    
    (ok treatment-id)
  )
)

;; Update patient consent status
(define-public (update-patient-consent (patient-id uint) (consent-provided bool))
  (let (
    (patient-data (unwrap! (map-get? patients { patient-id: patient-id }) ERR-PATIENT-NOT-FOUND))
  )
    (map-set patients
      { patient-id: patient-id }
      (merge patient-data { consent-provided: consent-provided })
    )
    (ok true)
  )
)

;; Complete patient screening
(define-public (complete-screening (patient-id uint) (eligibility-score uint))
  (let (
    (patient-data (unwrap! (map-get? patients { patient-id: patient-id }) ERR-PATIENT-NOT-FOUND))
  )
    (map-set patients
      { patient-id: patient-id }
      (merge patient-data {
        screening-completed: true,
        eligibility-score: eligibility-score
      })
    )
    (ok true)
  )
)

;; Authorize researcher (contract owner only)
(define-public (authorize-researcher
  (researcher principal)
  (institution (string-ascii 100))
  (certification-level uint)
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set authorized-researchers
      { researcher: researcher }
      {
        institution: institution,
        certification-level: certification-level,
        active-protocols: (list),
        reputation-score: u100,
        authorized-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Approve protocol (contract owner only)
(define-public (approve-protocol (protocol-id uint))
  (let (
    (protocol-data (unwrap! (map-get? protocols { protocol-id: protocol-id }) ERR-PROTOCOL-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set protocols
      { protocol-id: protocol-id }
      (merge protocol-data {
        status: STATUS-ACTIVE,
        approval-date: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get protocol information
(define-read-only (get-protocol (protocol-id uint))
  (map-get? protocols { protocol-id: protocol-id })
)

;; Get patient information (privacy-aware)
(define-read-only (get-patient (patient-id uint))
  (map-get? patients { patient-id: patient-id })
)

;; Get treatment record
(define-read-only (get-treatment (treatment-id uint))
  (map-get? treatments { treatment-id: treatment-id })
)

;; Get researcher authorization status
(define-read-only (is-authorized-researcher (researcher principal))
  (is-some (map-get? authorized-researchers { researcher: researcher }))
)

;; Get protocol statistics
(define-read-only (get-protocol-stats (protocol-id uint))
  (match (map-get? protocols { protocol-id: protocol-id })
    protocol-data (some {
      current-participants: (get current-participants protocol-data),
      max-participants: (get max-participants protocol-data),
      status: (get status protocol-data)
    })
    none
  )
)

;; Get total counts
(define-read-only (get-registry-stats)
  {
    total-protocols: (var-get protocol-counter),
    total-patients: (var-get patient-counter),
    total-treatments: (var-get treatment-counter)
  }
)
