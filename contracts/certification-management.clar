;; Certification Management Contract
;; Manages seed quality certificates, auditor network, and compliance tracking

;; Constants
(define-constant ERR-NOT-AUTHORIZED u600)
(define-constant ERR-CERTIFICATE-NOT-FOUND u601)
(define-constant ERR-AUDITOR-NOT-FOUND u602)
(define-constant ERR-ALREADY-EXISTS u603)
(define-constant ERR-INVALID-PARAMETERS u604)
(define-constant ERR-INVALID-GRADE u605)
(define-constant ERR-INVALID-STATUS u606)
(define-constant ERR-CERTIFICATE-EXPIRED u607)
(define-constant ERR-INSUFFICIENT-QUALITY u608)
(define-constant ERR-AUDIT-NOT-FOUND u609)

(define-constant CONTRACT-OWNER tx-sender)
(define-constant CERTIFICATE-VALIDITY-BLOCKS u26280) ;; ~6 months
(define-constant MIN-AUDIT-SCORE u70)
(define-constant RENEWAL-GRACE-PERIOD u4380) ;; ~1 month

;; Certificate grades
(define-constant GRADE-PREMIUM "premium")
(define-constant GRADE-STANDARD "standard")
(define-constant GRADE-COMMERCIAL "commercial")
(define-constant GRADE-BULK "bulk")

;; Certificate status
(define-constant STATUS-ACTIVE "active")
(define-constant STATUS-EXPIRED "expired")
(define-constant STATUS-REVOKED "revoked")
(define-constant STATUS-SUSPENDED "suspended")
(define-constant STATUS-PENDING "pending")

;; Audit types
(define-constant AUDIT-INITIAL "initial")
(define-constant AUDIT-RENEWAL "renewal")
(define-constant AUDIT-COMPLIANCE "compliance")
(define-constant AUDIT-INVESTIGATIVE "investigative")

;; Compliance standards
(define-constant STANDARD-ORGANIC "organic")
(define-constant STANDARD-NON-GMO "non-gmo")
(define-constant STANDARD-HEIRLOOM "heirloom")
(define-constant STANDARD-BIODYNAMIC "biodynamic")

;; Certified auditors and testing laboratories
(define-map certified-auditors
  { auditor-id: principal }
  {
    name: (string-ascii 100),
    organization: (string-ascii 100),
    specializations: (string-ascii 200),
    license-number: (string-ascii 50),
    accreditation-body: (string-ascii 100),
    is-active: bool,
    certification-date: uint,
    expiry-date: uint,
    audit-count: uint,
    quality-score: uint
  }
)

;; Seed quality certificates
(define-map seed-certificates
  { certificate-id: (string-ascii 64) }
  {
    batch-id: (string-ascii 64),
    variety-id: (string-ascii 64),
    producer: principal,
    issuing-auditor: principal,
    certificate-grade: (string-ascii 20),
    germination-rate: uint,
    purity-percentage: uint,
    moisture-content: uint,
    issue-date: uint,
    expiry-date: uint,
    status: (string-ascii 20),
    compliance-standards: (string-ascii 100),
    test-results-hash: (buff 32)
  }
)

;; Audit records
(define-map audit-records
  { audit-id: uint }
  {
    target-batch-id: (string-ascii 64),
    auditor: principal,
    audit-type: (string-ascii 20),
    audit-date: uint,
    completion-date: uint,
    overall-score: uint,
    findings: (string-ascii 300),
    recommendations: (string-ascii 300),
    is-passed: bool,
    certificate-issued: bool
  }
)

;; Compliance tracking
(define-map compliance-records
  { batch-id: (string-ascii 64), standard: (string-ascii 20) }
  {
    compliance-status: bool,
    verification-date: uint,
    verifying-auditor: principal,
    certification-body: (string-ascii 100),
    compliance-notes: (string-ascii 200),
    next-review-date: uint
  }
)

;; Certificate validation history
(define-map validation-history
  { certificate-id: (string-ascii 64), validation-id: uint }
  {
    validator: principal,
    validation-date: uint,
    validation-method: (string-ascii 50),
    validation-result: bool,
    validation-notes: (string-ascii 200)
  }
)

;; Auditor performance metrics
(define-map auditor-performance
  { auditor-id: principal }
  {
    total-audits-completed: uint,
    average-audit-score: uint,
    certificates-issued: uint,
    certificates-revoked: uint,
    compliance-rate: uint,
    customer-satisfaction: uint,
    last-performance-review: uint
  }
)

;; Certificate renewal requests
(define-map renewal-requests
  { request-id: uint }
  {
    original-certificate-id: (string-ascii 64),
    requesting-producer: principal,
    request-date: uint,
    target-renewal-date: uint,
    status: (string-ascii 20),
    assigned-auditor: principal,
    renewal-fee-paid: bool
  }
)

;; Quality assurance alerts
(define-map quality-alerts
  { alert-id: uint }
  {
    certificate-id: (string-ascii 64),
    alert-type: (string-ascii 50),
    severity-level: uint,
    description: (string-ascii 300),
    reported-by: principal,
    report-date: uint,
    investigation-status: (string-ascii 20),
    resolution: (string-ascii 300)
  }
)

;; Global counters
(define-data-var audit-counter uint u0)
(define-data-var validation-counter uint u0)
(define-data-var renewal-counter uint u0)
(define-data-var alert-counter uint u0)
(define-data-var total-certificates uint u0)
(define-data-var total-auditors uint u0)

;; System settings
(define-data-var certification-active bool true)
(define-data-var auto-renewal-enabled bool true)
(define-data-var min-certificate-score uint u75)

;; Private helper functions
(define-private (increment-audit-counter)
  (begin
    (var-set audit-counter (+ (var-get audit-counter) u1))
    (var-get audit-counter)
  )
)

(define-private (increment-validation-counter)
  (begin
    (var-set validation-counter (+ (var-get validation-counter) u1))
    (var-get validation-counter)
  )
)

(define-private (increment-renewal-counter)
  (begin
    (var-set renewal-counter (+ (var-get renewal-counter) u1))
    (var-get renewal-counter)
  )
)

(define-private (increment-alert-counter)
  (begin
    (var-set alert-counter (+ (var-get alert-counter) u1))
    (var-get alert-counter)
  )
)

(define-private (is-valid-grade (grade (string-ascii 20)))
  (or 
    (is-eq grade GRADE-PREMIUM)
    (or (is-eq grade GRADE-STANDARD)
    (or (is-eq grade GRADE-COMMERCIAL)
        (is-eq grade GRADE-BULK))))
)

(define-private (is-valid-status (status (string-ascii 20)))
  (or 
    (is-eq status STATUS-ACTIVE)
    (or (is-eq status STATUS-EXPIRED)
    (or (is-eq status STATUS-REVOKED)
    (or (is-eq status STATUS-SUSPENDED)
        (is-eq status STATUS-PENDING)))))
)

(define-private (is-valid-audit-type (audit-type (string-ascii 20)))
  (or 
    (is-eq audit-type AUDIT-INITIAL)
    (or (is-eq audit-type AUDIT-RENEWAL)
    (or (is-eq audit-type AUDIT-COMPLIANCE)
        (is-eq audit-type AUDIT-INVESTIGATIVE))))
)

(define-private (calculate-certificate-grade (germination uint) (purity uint) (moisture uint))
  (let
    (
      (overall-score (/ (+ germination purity (- u100 moisture)) u3))
    )
    (if (>= overall-score u95)
      GRADE-PREMIUM
      (if (>= overall-score u85)
        GRADE-STANDARD
        (if (>= overall-score u75)
          GRADE-COMMERCIAL
          GRADE-BULK)))
  )
)

(define-private (is-certificate-expired (certificate-id (string-ascii 64)))
  (match (map-get? seed-certificates { certificate-id: certificate-id })
    cert (> stacks-block-height (get expiry-date cert))
    true)
)

(define-private (update-auditor-performance (auditor principal) (audit-score uint) (certificate-issued bool))
  (match (map-get? auditor-performance { auditor-id: auditor })
    existing-performance
      (let
        (
          (new-audit-count (+ (get total-audits-completed existing-performance) u1))
          (new-avg-score (/ (+ (* (get average-audit-score existing-performance) (get total-audits-completed existing-performance)) audit-score) new-audit-count))
        )
        (map-set auditor-performance
          { auditor-id: auditor }
          (merge existing-performance
                 {
                   total-audits-completed: new-audit-count,
                   average-audit-score: new-avg-score,
                   certificates-issued: (if certificate-issued (+ (get certificates-issued existing-performance) u1) (get certificates-issued existing-performance))
                 }))
      )
    ;; Create new performance record
    (map-set auditor-performance
      { auditor-id: auditor }
      {
        total-audits-completed: u1,
        average-audit-score: audit-score,
        certificates-issued: (if certificate-issued u1 u0),
        certificates-revoked: u0,
        compliance-rate: u100,
        customer-satisfaction: u0,
        last-performance-review: stacks-block-height
      })
  )
)

;; Public functions

;; Register certified auditor
(define-public (register-auditor 
  (name (string-ascii 100))
  (organization (string-ascii 100))
  (specializations (string-ascii 200))
  (license-number (string-ascii 50))
  (accreditation-body (string-ascii 100))
)
  (let
    (
      (auditor tx-sender)
    )
    (asserts! (var-get certification-active) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-none (map-get? certified-auditors { auditor-id: auditor })) (err ERR-ALREADY-EXISTS))
    
    (map-set certified-auditors
      { auditor-id: auditor }
      {
        name: name,
        organization: organization,
        specializations: specializations,
        license-number: license-number,
        accreditation-body: accreditation-body,
        is-active: false, ;; Requires admin activation
        certification-date: stacks-block-height,
        expiry-date: (+ stacks-block-height CERTIFICATE-VALIDITY-BLOCKS),
        audit-count: u0,
        quality-score: u0
      }
    )
    
    (var-set total-auditors (+ (var-get total-auditors) u1))
    (ok auditor)
  )
)

;; Activate auditor (admin function)
(define-public (activate-auditor (auditor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-some (map-get? certified-auditors { auditor-id: auditor })) (err ERR-AUDITOR-NOT-FOUND))
    
    (map-set certified-auditors
      { auditor-id: auditor }
      (merge (unwrap-panic (map-get? certified-auditors { auditor-id: auditor }))
             { is-active: true })
    )
    (ok true)
  )
)

;; Issue seed certificate
(define-public (issue-certificate 
  (certificate-id (string-ascii 64))
  (batch-id (string-ascii 64))
  (variety-id (string-ascii 64))
  (producer principal)
  (germination-rate uint)
  (purity-percentage uint)
  (moisture-content uint)
  (compliance-standards (string-ascii 100))
  (test-results-hash (buff 32))
)
  (let
    (
      (auditor tx-sender)
      (certificate-grade (calculate-certificate-grade germination-rate purity-percentage moisture-content))
      (overall-score (/ (+ germination-rate purity-percentage (- u100 moisture-content)) u3))
    )
    (asserts! (var-get certification-active) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-some (map-get? certified-auditors { auditor-id: auditor })) (err ERR-AUDITOR-NOT-FOUND))
    (asserts! (get is-active (unwrap-panic (map-get? certified-auditors { auditor-id: auditor }))) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-none (map-get? seed-certificates { certificate-id: certificate-id })) (err ERR-ALREADY-EXISTS))
    (asserts! (>= overall-score (var-get min-certificate-score)) (err ERR-INSUFFICIENT-QUALITY))
    (asserts! (<= germination-rate u100) (err ERR-INVALID-PARAMETERS))
    (asserts! (<= purity-percentage u100) (err ERR-INVALID-PARAMETERS))
    (asserts! (<= moisture-content u100) (err ERR-INVALID-PARAMETERS))
    
    (map-set seed-certificates
      { certificate-id: certificate-id }
      {
        batch-id: batch-id,
        variety-id: variety-id,
        producer: producer,
        issuing-auditor: auditor,
        certificate-grade: certificate-grade,
        germination-rate: germination-rate,
        purity-percentage: purity-percentage,
        moisture-content: moisture-content,
        issue-date: stacks-block-height,
        expiry-date: (+ stacks-block-height CERTIFICATE-VALIDITY-BLOCKS),
        status: STATUS-ACTIVE,
        compliance-standards: compliance-standards,
        test-results-hash: test-results-hash
      }
    )
    
    ;; Update auditor statistics
    (map-set certified-auditors
      { auditor-id: auditor }
      (merge (unwrap-panic (map-get? certified-auditors { auditor-id: auditor }))
             { audit-count: (+ (get audit-count (unwrap-panic (map-get? certified-auditors { auditor-id: auditor }))) u1) })
    )
    
    ;; Update auditor performance
    (update-auditor-performance auditor overall-score true)
    
    (var-set total-certificates (+ (var-get total-certificates) u1))
    (ok certificate-id)
  )
)

;; Conduct audit
(define-public (conduct-audit 
  (target-batch-id (string-ascii 64))
  (audit-type (string-ascii 20))
  (findings (string-ascii 300))
  (recommendations (string-ascii 300))
  (overall-score uint)
)
  (let
    (
      (auditor tx-sender)
      (audit-id (increment-audit-counter))
      (is-passed (>= overall-score MIN-AUDIT-SCORE))
    )
    (asserts! (var-get certification-active) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-some (map-get? certified-auditors { auditor-id: auditor })) (err ERR-AUDITOR-NOT-FOUND))
    (asserts! (get is-active (unwrap-panic (map-get? certified-auditors { auditor-id: auditor }))) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-valid-audit-type audit-type) (err ERR-INVALID-PARAMETERS))
    (asserts! (<= overall-score u100) (err ERR-INVALID-PARAMETERS))
    
    (map-set audit-records
      { audit-id: audit-id }
      {
        target-batch-id: target-batch-id,
        auditor: auditor,
        audit-type: audit-type,
        audit-date: stacks-block-height,
        completion-date: stacks-block-height,
        overall-score: overall-score,
        findings: findings,
        recommendations: recommendations,
        is-passed: is-passed,
        certificate-issued: false
      }
    )
    
    ;; Update auditor performance
    (update-auditor-performance auditor overall-score false)
    
    (ok audit-id)
  )
)

;; Validate certificate
(define-public (validate-certificate (certificate-id (string-ascii 64)) (validation-method (string-ascii 50)) (validation-notes (string-ascii 200)))
  (let
    (
      (validator tx-sender)
      (validation-id (increment-validation-counter))
      (certificate (unwrap! (map-get? seed-certificates { certificate-id: certificate-id }) (err ERR-CERTIFICATE-NOT-FOUND)))
      (is-valid (and (is-eq (get status certificate) STATUS-ACTIVE) (not (is-certificate-expired certificate-id))))
    )
    (asserts! (var-get certification-active) (err ERR-NOT-AUTHORIZED))
    
    (map-set validation-history
      { certificate-id: certificate-id, validation-id: validation-id }
      {
        validator: validator,
        validation-date: stacks-block-height,
        validation-method: validation-method,
        validation-result: is-valid,
        validation-notes: validation-notes
      }
    )
    
    (ok is-valid)
  )
)

;; Update compliance status
(define-public (update-compliance-status 
  (batch-id (string-ascii 64))
  (standard (string-ascii 20))
  (compliance-status bool)
  (certification-body (string-ascii 100))
  (compliance-notes (string-ascii 200))
)
  (let
    (
      (auditor tx-sender)
    )
    (asserts! (var-get certification-active) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-some (map-get? certified-auditors { auditor-id: auditor })) (err ERR-AUDITOR-NOT-FOUND))
    (asserts! (get is-active (unwrap-panic (map-get? certified-auditors { auditor-id: auditor }))) (err ERR-NOT-AUTHORIZED))
    
    (map-set compliance-records
      { batch-id: batch-id, standard: standard }
      {
        compliance-status: compliance-status,
        verification-date: stacks-block-height,
        verifying-auditor: auditor,
        certification-body: certification-body,
        compliance-notes: compliance-notes,
        next-review-date: (+ stacks-block-height CERTIFICATE-VALIDITY-BLOCKS)
      }
    )
    
    (ok compliance-status)
  )
)

;; Revoke certificate
(define-public (revoke-certificate (certificate-id (string-ascii 64)) (reason (string-ascii 200)))
  (let
    (
      (certificate (unwrap! (map-get? seed-certificates { certificate-id: certificate-id }) (err ERR-CERTIFICATE-NOT-FOUND)))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-eq (get status certificate) STATUS-ACTIVE) (err ERR-INVALID-STATUS))
    
    (map-set seed-certificates
      { certificate-id: certificate-id }
      (merge certificate { status: STATUS-REVOKED })
    )
    
    ;; Update auditor performance (penalty for revocation)
    (match (map-get? auditor-performance { auditor-id: (get issuing-auditor certificate) })
      performance
        (map-set auditor-performance
          { auditor-id: (get issuing-auditor certificate) }
          (merge performance
                 { certificates-revoked: (+ (get certificates-revoked performance) u1) }))
      true
    )
    
    (ok true)
  )
)

;; Request certificate renewal
(define-public (request-renewal (certificate-id (string-ascii 64)) (target-renewal-date uint))
  (let
    (
      (producer tx-sender)
      (request-id (increment-renewal-counter))
      (certificate (unwrap! (map-get? seed-certificates { certificate-id: certificate-id }) (err ERR-CERTIFICATE-NOT-FOUND)))
    )
    (asserts! (is-eq producer (get producer certificate)) (err ERR-NOT-AUTHORIZED))
    (asserts! (var-get auto-renewal-enabled) (err ERR-NOT-AUTHORIZED))
    
    (map-set renewal-requests
      { request-id: request-id }
      {
        original-certificate-id: certificate-id,
        requesting-producer: producer,
        request-date: stacks-block-height,
        target-renewal-date: target-renewal-date,
        status: STATUS-PENDING,
        assigned-auditor: (get issuing-auditor certificate),
        renewal-fee-paid: false
      }
    )
    
    (ok request-id)
  )
)

;; Report quality alert
(define-public (report-quality-alert 
  (certificate-id (string-ascii 64))
  (alert-type (string-ascii 50))
  (severity-level uint)
  (description (string-ascii 300))
)
  (let
    (
      (reporter tx-sender)
      (alert-id (increment-alert-counter))
    )
    (asserts! (var-get certification-active) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-some (map-get? seed-certificates { certificate-id: certificate-id })) (err ERR-CERTIFICATE-NOT-FOUND))
    (asserts! (<= severity-level u5) (err ERR-INVALID-PARAMETERS))
    
    (map-set quality-alerts
      { alert-id: alert-id }
      {
        certificate-id: certificate-id,
        alert-type: alert-type,
        severity-level: severity-level,
        description: description,
        reported-by: reporter,
        report-date: stacks-block-height,
        investigation-status: STATUS-PENDING,
        resolution: ""
      }
    )
    
    (ok alert-id)
  )
)

;; Read-only functions

(define-read-only (get-auditor (auditor-id principal))
  (map-get? certified-auditors { auditor-id: auditor-id })
)

(define-read-only (get-certificate (certificate-id (string-ascii 64)))
  (map-get? seed-certificates { certificate-id: certificate-id })
)

(define-read-only (get-audit-record (audit-id uint))
  (map-get? audit-records { audit-id: audit-id })
)

(define-read-only (get-compliance-record (batch-id (string-ascii 64)) (standard (string-ascii 20)))
  (map-get? compliance-records { batch-id: batch-id, standard: standard })
)

(define-read-only (get-validation-history (certificate-id (string-ascii 64)) (validation-id uint))
  (map-get? validation-history { certificate-id: certificate-id, validation-id: validation-id })
)

(define-read-only (get-auditor-performance (auditor-id principal))
  (map-get? auditor-performance { auditor-id: auditor-id })
)

(define-read-only (get-renewal-request (request-id uint))
  (map-get? renewal-requests { request-id: request-id })
)

(define-read-only (get-quality-alert (alert-id uint))
  (map-get? quality-alerts { alert-id: alert-id })
)

(define-read-only (get-certification-stats)
  {
    total-certificates: (var-get total-certificates),
    total-auditors: (var-get total-auditors),
    total-audits: (var-get audit-counter),
    total-validations: (var-get validation-counter),
    total-renewals: (var-get renewal-counter),
    total-alerts: (var-get alert-counter),
    certification-active: (var-get certification-active)
  }
)

(define-read-only (check-certificate-validity (certificate-id (string-ascii 64)))
  (match (map-get? seed-certificates { certificate-id: certificate-id })
    certificate
      {
        exists: true,
        is-active: (is-eq (get status certificate) STATUS-ACTIVE),
        is-expired: (is-certificate-expired certificate-id),
        expiry-date: (get expiry-date certificate),
        current-block: stacks-block-height
      }
    {
      exists: false,
      is-active: false,
      is-expired: true,
      expiry-date: u0,
      current-block: stacks-block-height
    }
  )
)

(define-read-only (verify-certificate-authenticity (certificate-id (string-ascii 64)) (test-results-hash (buff 32)))
  (match (map-get? seed-certificates { certificate-id: certificate-id })
    certificate (is-eq (get test-results-hash certificate) test-results-hash)
    false
  )
)

