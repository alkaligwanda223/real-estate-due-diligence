(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_REPORT_NOT_FOUND (err u101))
(define-constant ERR_INVALID_DATA (err u102))
(define-constant ERR_INSPECTION_NOT_FOUND (err u103))

(define-map due-diligence-reports
  { report-id: uint }
  {
    property-address: (string-ascii 100),
    client: principal,
    inspector: principal,
    report-type: (string-ascii 50),
    status: (string-ascii 20),
    completion-date: (optional uint),
    total-score: uint,
    findings-count: uint,
    creation-date: uint
  }
)

(define-map inspection-findings
  { report-id: uint, finding-id: uint }
  {
    category: (string-ascii 50),
    severity: (string-ascii 20),
    description: (string-ascii 200),
    recommended-action: (string-ascii 200),
    estimated-cost: uint,
    discovery-date: uint
  }
)

(define-map risk-assessments
  { report-id: uint }
  {
    overall-risk: (string-ascii 20),
    financial-risk: uint,
    structural-risk: uint,
    legal-risk: uint,
    environmental-risk: uint,
    assessment-date: uint
  }
)

(define-data-var next-report-id uint u1)
(define-data-var next-finding-id uint u1)

(define-public (create-due-diligence-report
  (property-address (string-ascii 100))
  (report-type (string-ascii 50)))
  (let ((report-id (var-get next-report-id)))
    (map-set due-diligence-reports
      { report-id: report-id }
      {
        property-address: property-address,
        client: tx-sender,
        inspector: tx-sender,
        report-type: report-type,
        status: "pending",
        completion-date: none,
        total-score: u0,
        findings-count: u0,
        creation-date: stacks-block-height
      })
    (var-set next-report-id (+ report-id u1))
    (ok report-id)))

(define-public (complete-due-diligence
  (report-id uint)
  (final-score uint))
  (let ((report (unwrap! (map-get? due-diligence-reports { report-id: report-id }) ERR_REPORT_NOT_FOUND)))
    (asserts! (is-eq (get inspector report) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (<= final-score u100) ERR_INVALID_DATA)
    (map-set due-diligence-reports
      { report-id: report-id }
      (merge report {
        status: "completed",
        completion-date: (some stacks-block-height),
        total-score: final-score
      }))
    (ok true)))

(define-read-only (get-due-diligence-report (report-id uint))
  (map-get? due-diligence-reports { report-id: report-id }))

(define-read-only (get-inspection-finding (report-id uint) (finding-id uint))
  (map-get? inspection-findings { report-id: report-id, finding-id: finding-id }))

(define-read-only (get-risk-assessment (report-id uint))
  (map-get? risk-assessments { report-id: report-id }))

(define-read-only (get-report-status (report-id uint))
  (match (map-get? due-diligence-reports { report-id: report-id })
    report (ok (get status report))
    (err ERR_REPORT_NOT_FOUND)))

(define-read-only (get-next-report-id)
  (var-get next-report-id))
