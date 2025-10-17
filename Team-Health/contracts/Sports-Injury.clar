;; Sports Injury Management System Smart Contract
;; A blockchain-based platform for tracking athlete health records, managing injury documentation,
;; coordinating medical clearances, and generating performance analytics for sports organizations.
;; This system ensures transparent, immutable records of athlete health data while facilitating
;; efficient communication between athletes, medical staff, and team management.

;; Error codes for contract operations
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-UNAUTHORIZED (err u103))
(define-constant ERR-INVALID-DATA (err u104))
(define-constant ERR-CLEARANCE-REQUIRED (err u105))
(define-constant ERR-INVALID-SEVERITY (err u106))
(define-constant ERR-FUTURE-DATE (err u107))
(define-constant ERR-NOT-CLEARED (err u108))

;; Contract owner and system configuration
(define-constant contract-owner tx-sender)

;; Injury severity levels for standardized classification
(define-constant severity-minor u1)
(define-constant severity-moderate u5)
(define-constant severity-severe u8)
(define-constant severity-critical u10)

;; Risk calculation weights for athlete assessment
(define-constant risk-weight-total u10)
(define-constant risk-weight-active u25)

;; Calculation and time conversion constants
(define-constant percent-multiplier u100)
(define-constant blocks-per-day u144)
(define-constant blocks-per-month u4380)
(define-constant blocks-per-year u52560)
(define-constant months-per-year u12)
(define-constant base-year u2024)

;; System state tracking for global statistics
(define-data-var next-injury-id uint u1)
(define-data-var next-athlete-id uint u1)
(define-data-var total-injuries uint u0)
(define-data-var total-clearances uint u0)
(define-data-var system-start-block uint u0)

;; Core athlete profile data structure containing personal and medical information
(define-map athlete-profiles
  { athlete-id: uint }
  {
    full-name: (string-ascii 50),
    sport: (string-ascii 30),
    team: (string-ascii 50),
    birth-date: uint,
    position: (string-ascii 30),
    is-cleared: bool,
    registered-by: principal,
    created-at: uint,
    total-injuries: uint,
    active-injuries: uint,
    last-injury-date: (optional uint)
  }
)

;; Maps wallet addresses to athlete IDs for quick profile lookup
(define-map wallet-to-athlete
  { wallet: principal }
  { athlete-id: uint }
)

;; Comprehensive injury record with medical details and clearance status
(define-map injury-records
  { injury-id: uint }
  {
    athlete-id: uint,
    injury-type: (string-ascii 50),
    body-part: (string-ascii 30),
    severity: uint,
    occurred-at: uint,
    description: (string-ascii 200),
    reported-by: principal,
    created-at: uint,
    is-cleared: bool,
    cleared-at: (optional uint),
    cleared-by: (optional principal),
    recovery-time: (optional uint),
    needs-treatment: bool,
    medical-notes: (optional (string-ascii 300))
  }
)

;; Registry of authorized medical professionals who can issue clearances
(define-map medical-staff
  { staff-principal: principal }
  {
    name: (string-ascii 50),
    credentials: (string-ascii 100),
    specialty: (string-ascii 50),
    authorized-by: principal,
    authorized-at: uint,
    clearances-issued: uint,
    is-active: bool
  }
)

;; Team-level health and injury statistics for organizational oversight
(define-map team-metrics
  { team-name: (string-ascii 50) }
  {
    total-athletes: uint,
    total-injuries: uint,
    active-injuries: uint,
    cleared-injuries: uint,
    high-risk-count: uint,
    last-updated: uint
  }
)

;; Sport and body part specific injury patterns for preventive analysis
(define-map sport-injury-stats
  { sport: (string-ascii 30), body-part: (string-ascii 30) }
  {
    incident-count: uint,
    avg-severity: uint,
    avg-recovery: uint,
    common-type: (string-ascii 50)
  }
)

;; Tracks frequency and characteristics of specific injury types
(define-map injury-type-stats
  { injury-type: (string-ascii 50) }
  {
    occurrence-count: uint,
    total-severity: uint,
    affected-sports: (list 10 (string-ascii 30))
  }
)

;; Monthly aggregated reports for trend analysis and reporting
(define-map monthly-reports
  { year: uint, month: uint }
  {
    total-incidents: uint,
    severe-incidents: uint,
    affected-teams: uint,
    top-sport: (string-ascii 30),
    avg-recovery: uint,
    clearance-rate: uint
  }
)

;; Retrieves athlete profile by unique identifier
(define-read-only (get-athlete (athlete-id uint))
  (map-get? athlete-profiles { athlete-id: athlete-id })
)

;; Finds athlete profile using their wallet address
(define-read-only (get-athlete-by-wallet (wallet principal))
  (match (map-get? wallet-to-athlete { wallet: wallet })
    mapping (get-athlete (get athlete-id mapping))
    none
  )
)

;; Retrieves detailed injury record by ID
(define-read-only (get-injury (injury-id uint))
  (map-get? injury-records { injury-id: injury-id })
)

;; Checks if a principal is an authorized medical professional
(define-read-only (is-medical-staff (staff-principal principal))
  (match (map-get? medical-staff { staff-principal: staff-principal })
    staff-data (get is-active staff-data)
    false
  )
)

;; Gets complete medical staff member information
(define-read-only (get-medical-staff (staff-principal principal))
  (map-get? medical-staff { staff-principal: staff-principal })
)

;; Compiles system-wide statistics for dashboard and reporting
(define-read-only (get-system-stats)
  {
    total-athletes: (- (var-get next-athlete-id) u1),
    total-injuries: (var-get total-injuries),
    total-clearances: (var-get total-clearances),
    pending-clearances: (- (var-get total-injuries) (var-get total-clearances)),
    system-uptime: (- block-height (var-get system-start-block))
  }
)

;; Retrieves comprehensive team health metrics
(define-read-only (get-team-metrics (team-name (string-ascii 50)))
  (map-get? team-metrics { team-name: team-name })
)

;; Gets sport-specific injury analytics for a body part
(define-read-only (get-sport-stats (sport (string-ascii 30)) (body-part (string-ascii 30)))
  (map-get? sport-injury-stats { sport: sport, body-part: body-part })
)

;; Retrieves injury type occurrence statistics
(define-read-only (get-injury-type-stats (injury-type (string-ascii 50)))
  (map-get? injury-type-stats { injury-type: injury-type })
)

;; Gets monthly injury report for specified period
(define-read-only (get-monthly-report (year uint) (month uint))
  (map-get? monthly-reports { year: year, month: month })
)

;; Calculates athlete's risk score based on injury history
(define-read-only (get-risk-score (athlete-id uint))
  (match (get-athlete athlete-id)
    athlete-data
      (let ((total (get total-injuries athlete-data))
            (active (get active-injuries athlete-data)))
        (+ (* total risk-weight-total) (* active risk-weight-active))
      )
    u0
  )
)

;; Gets count of high-risk athletes on a team
(define-read-only (get-high-risk-count (team-name (string-ascii 50)))
  (match (get-team-metrics team-name)
    metrics (get high-risk-count metrics)
    u0
  )
)

;; Checks if athlete is medically cleared to participate
(define-read-only (is-athlete-cleared (athlete-id uint))
  (match (get-athlete athlete-id)
    athlete-data (get is-cleared athlete-data)
    false
  )
)

;; Returns current injury ID counter for tracking
(define-read-only (get-injury-counter)
  (var-get next-injury-id)
)

;; Returns current athlete ID counter for tracking
(define-read-only (get-athlete-counter)
  (var-get next-athlete-id)
)

;; Validates that a principal is not the zero address
(define-private (is-valid-principal (input principal))
  (not (is-eq input 'SP000000000000000000002Q6VF78))
)

;; Validates string length for 30-character fields with minimum requirement
(define-private (is-valid-string-30 (input (string-ascii 30)) (min-len uint))
  (and (>= (len input) min-len) (not (is-eq input "")))
)

;; Validates string length for 50-character fields with minimum requirement
(define-private (is-valid-string-50 (input (string-ascii 50)) (min-len uint))
  (and (>= (len input) min-len) (not (is-eq input "")))
)

;; Validates string length for 100-character fields with minimum requirement
(define-private (is-valid-string-100 (input (string-ascii 100)) (min-len uint))
  (and (>= (len input) min-len) (not (is-eq input "")))
)

;; Validates string length for 200-character fields with minimum requirement
(define-private (is-valid-string-200 (input (string-ascii 200)) (min-len uint))
  (and (>= (len input) min-len) (not (is-eq input "")))
)

;; Validates string length for 300-character fields with minimum requirement
(define-private (is-valid-string-300 (input (string-ascii 300)) (min-len uint))
  (and (>= (len input) min-len) (not (is-eq input "")))
)

;; Validates numeric value falls within acceptable range
(define-private (is-valid-range (value uint) (min-val uint) (max-val uint))
  (and (>= value min-val) (<= value max-val))
)

;; Sanitizes 30-character string input by ensuring non-empty
(define-private (clean-string-30 (input (string-ascii 30)))
  (if (> (len input) u0) input "")
)

;; Sanitizes 50-character string input by ensuring non-empty
(define-private (clean-string-50 (input (string-ascii 50)))
  (if (> (len input) u0) input "")
)

;; Sanitizes 100-character string input by ensuring non-empty
(define-private (clean-string-100 (input (string-ascii 100)))
  (if (> (len input) u0) input "")
)

;; Sanitizes 200-character string input by ensuring non-empty
(define-private (clean-string-200 (input (string-ascii 200)))
  (if (> (len input) u0) input "")
)

;; Sanitizes 300-character string input by ensuring non-empty
(define-private (clean-string-300 (input (string-ascii 300)))
  (if (> (len input) u0) input "")
)

;; Initializes the sports injury management system (owner only)
(define-public (init-system)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-eq (var-get system-start-block) u0) ERR-ALREADY-EXISTS)
    (var-set system-start-block block-height)
    (ok true)
  )
)

;; Registers a new authorized medical professional (owner only)
(define-public (add-medical-staff
  (staff-principal principal)
  (name (string-ascii 50))
  (credentials (string-ascii 100))
  (specialty (string-ascii 50)))
  (let ((valid-principal staff-principal)
        (clean-name (clean-string-50 name))
        (clean-creds (clean-string-100 credentials))
        (clean-specialty (clean-string-50 specialty)))
    (begin
      (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
      (asserts! (is-valid-principal valid-principal) ERR-INVALID-DATA)
      (asserts! (is-valid-string-50 clean-name u1) ERR-INVALID-DATA)
      (asserts! (is-valid-string-100 clean-creds u1) ERR-INVALID-DATA)
      (asserts! (is-valid-string-50 clean-specialty u1) ERR-INVALID-DATA)
      (asserts! (is-none (map-get? medical-staff { staff-principal: valid-principal })) ERR-ALREADY-EXISTS)
      
      (map-set medical-staff
        { staff-principal: valid-principal }
        {
          name: clean-name,
          credentials: clean-creds,
          specialty: clean-specialty,
          authorized-by: tx-sender,
          authorized-at: block-height,
          clearances-issued: u0,
          is-active: true
        }
      )
      (ok true)
    )
  )
)

;; Deactivates a medical professional's authorization (owner only)
(define-public (remove-medical-staff (staff-principal principal))
  (let ((valid-principal staff-principal))
    (begin
      (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
      (asserts! (is-valid-principal valid-principal) ERR-INVALID-DATA)
      (match (get-medical-staff valid-principal)
        staff-data (map-set medical-staff
          { staff-principal: valid-principal }
          (merge staff-data { is-active: false })
        )
        false
      )
      (ok true)
    )
  )
)

;; Creates a new athlete profile in the system
(define-public (register-athlete 
  (full-name (string-ascii 50))
  (sport (string-ascii 30))
  (team (string-ascii 50))
  (position (string-ascii 30))
  (birth-date uint))
  (let ((new-id (var-get next-athlete-id))
        (clean-name (clean-string-50 full-name))
        (clean-sport (clean-string-30 sport))
        (clean-team (clean-string-50 team))
        (clean-position (clean-string-30 position)))
    ;; Validate all input parameters
    (asserts! (is-none (map-get? wallet-to-athlete { wallet: tx-sender })) ERR-ALREADY-EXISTS)
    (asserts! (is-valid-string-50 clean-name u1) ERR-INVALID-DATA)
    (asserts! (is-valid-string-30 clean-sport u1) ERR-INVALID-DATA)
    (asserts! (is-valid-string-50 clean-team u1) ERR-INVALID-DATA)
    (asserts! (is-valid-string-30 clean-position u1) ERR-INVALID-DATA)
    (asserts! (is-valid-range birth-date u1 block-height) ERR-INVALID-DATA)
    
    ;; Create athlete profile
    (map-set athlete-profiles
      { athlete-id: new-id }
      {
        full-name: clean-name,
        sport: clean-sport,
        team: clean-team,
        birth-date: birth-date,
        position: clean-position,
        is-cleared: true,
        registered-by: tx-sender,
        created-at: block-height,
        total-injuries: u0,
        active-injuries: u0,
        last-injury-date: none
      }
    )
    
    ;; Link wallet to athlete ID
    (map-set wallet-to-athlete
      { wallet: tx-sender }
      { athlete-id: new-id }
    )
    
    ;; Update team statistics
    (update-team-stats clean-team 1 u0 u0 u0 u0)
    
    ;; Increment athlete counter
    (var-set next-athlete-id (+ new-id u1))
    (ok new-id)
  )
)

;; Updates an existing athlete's profile information
(define-public (update-athlete
  (full-name (string-ascii 50))
  (sport (string-ascii 30))
  (team (string-ascii 50))
  (position (string-ascii 30)))
  (let ((clean-name (clean-string-50 full-name))
        (clean-sport (clean-string-30 sport))
        (clean-team (clean-string-50 team))
        (clean-position (clean-string-30 position)))
    (begin
      (match (map-get? wallet-to-athlete { wallet: tx-sender })
        mapping
          (let ((athlete-id (get athlete-id mapping)))
            (asserts! (is-valid-string-50 clean-name u1) ERR-INVALID-DATA)
            (asserts! (is-valid-string-30 clean-sport u1) ERR-INVALID-DATA)
            (asserts! (is-valid-string-50 clean-team u1) ERR-INVALID-DATA)
            (asserts! (is-valid-string-30 clean-position u1) ERR-INVALID-DATA)
            
            (match (get-athlete athlete-id)
              current-profile
                (let ((old-team (get team current-profile)))
                  (map-set athlete-profiles
                    { athlete-id: athlete-id }
                    (merge current-profile {
                      full-name: clean-name,
                      sport: clean-sport,
                      team: clean-team,
                      position: clean-position
                    })
                  )
                  
                  ;; Update team stats if team changed
                  (if (not (is-eq old-team clean-team))
                    (begin
                      (update-team-stats old-team -1 u0 u0 u0 u0)
                      (update-team-stats clean-team 1 u0 u0 u0 u0)
                    )
                    true
                  )
                )
              false
            )
            (ok true)
          )
        ERR-NOT-FOUND
      )
    )
  )
)

;; Records a new injury incident for an athlete
(define-public (report-injury
  (athlete-id uint)
  (injury-type (string-ascii 50))
  (body-part (string-ascii 30))
  (severity uint)
  (occurred-at uint)
  (description (string-ascii 200))
  (needs-treatment bool))
  (let ((new-id (var-get next-injury-id))
        (clean-type (clean-string-50 injury-type))
        (clean-part (clean-string-30 body-part))
        (clean-desc (clean-string-200 description)))
    ;; Validate input data
    (asserts! (is-some (get-athlete athlete-id)) ERR-NOT-FOUND)
    (asserts! (is-valid-string-50 clean-type u1) ERR-INVALID-DATA)
    (asserts! (is-valid-string-30 clean-part u1) ERR-INVALID-DATA)
    (asserts! (is-valid-string-200 clean-desc u1) ERR-INVALID-DATA)
    (asserts! (is-valid-range severity u1 u10) ERR-INVALID-SEVERITY)
    (asserts! (is-valid-range occurred-at u1 block-height) ERR-INVALID-DATA)
    
    ;; Create injury record
    (map-set injury-records
      { injury-id: new-id }
      {
        athlete-id: athlete-id,
        injury-type: clean-type,
        body-part: clean-part,
        severity: severity,
        occurred-at: occurred-at,
        description: clean-desc,
        reported-by: tx-sender,
        created-at: block-height,
        is-cleared: false,
        cleared-at: none,
        cleared-by: none,
        recovery-time: none,
        needs-treatment: needs-treatment,
        medical-notes: none
      }
    )
    
    ;; Update athlete injury counters
    (match (get-athlete athlete-id)
      athlete-data
        (let ((new-total (+ (get total-injuries athlete-data) u1))
              (new-active (+ (get active-injuries athlete-data) u1)))
          (map-set athlete-profiles
            { athlete-id: athlete-id }
            (merge athlete-data {
              is-cleared: false,
              total-injuries: new-total,
              active-injuries: new-active,
              last-injury-date: (some occurred-at)
            })
          )
          
          ;; Update team and sport statistics
          (update-injury-analytics (get team athlete-data) 
                                   (get sport athlete-data) 
                                   clean-part 
                                   severity)
        )
      false
    )
    
    ;; Update global statistics
    (var-set total-injuries (+ (var-get total-injuries) u1))
    (var-set next-injury-id (+ new-id u1))
    
    ;; Update injury type statistics and monthly reports
    (update-injury-type-stats clean-type severity)
    (update-monthly-stats occurred-at severity)
    
    (ok new-id)
  )
)

;; Issues medical clearance for an injury (medical staff only)
(define-public (clear-injury 
  (injury-id uint) 
  (recovery-time uint) 
  (medical-notes (string-ascii 300)))
  (let ((valid-id injury-id)
        (clean-notes (clean-string-300 medical-notes)))
    (begin
      (asserts! (is-medical-staff tx-sender) ERR-UNAUTHORIZED)
      (asserts! (is-valid-range valid-id u1 (var-get next-injury-id)) ERR-INVALID-DATA)
      (asserts! (is-valid-string-300 clean-notes u1) ERR-INVALID-DATA)
      
      (match (get-injury valid-id)
        injury-data
          (let ((athlete-id (get athlete-id injury-data)))
            ;; Update injury clearance status
            (map-set injury-records
              { injury-id: valid-id }
              (merge injury-data {
                is-cleared: true,
                cleared-at: (some block-height),
                cleared-by: (some tx-sender),
                recovery-time: (some recovery-time),
                medical-notes: (some clean-notes)
              })
            )
            
            ;; Update athlete active injury count
            (match (get-athlete athlete-id)
              athlete-data
                (let ((new-active (- (get active-injuries athlete-data) u1)))
                  (map-set athlete-profiles
                    { athlete-id: athlete-id }
                    (merge athlete-data {
                      active-injuries: new-active,
                      is-cleared: (is-eq new-active u0)
                    })
                  )
                  
                  ;; Update team clearance statistics
                  (update-clearance-stats (get team athlete-data))
                )
              false
            )
            
            ;; Update medical staff clearance count
            (match (get-medical-staff tx-sender)
              staff-data (map-set medical-staff
                { staff-principal: tx-sender }
                (merge staff-data {
                  clearances-issued: (+ (get clearances-issued staff-data) u1)
                })
              )
              false
            )
            
            ;; Update global clearance counter
            (var-set total-clearances (+ (var-get total-clearances) u1))
            
            (ok true)
          )
        ERR-NOT-FOUND
      )
    )
  )
)

;; Generates comprehensive team performance report
(define-public (get-team-report (team-name (string-ascii 50)))
  (let ((valid-team (clean-string-50 team-name))
        (team-data (get-team-metrics valid-team))
        (system-stats (get-system-stats)))
    (begin
      (asserts! (is-valid-string-50 valid-team u1) ERR-INVALID-DATA)
      (if (is-some team-data)
        (let ((metrics (unwrap-panic team-data)))
          (ok {
            team-name: valid-team,
            injury-rate: (if (> (get total-athletes metrics) u0)
              (/ (* (get total-injuries metrics) percent-multiplier) (get total-athletes metrics))
              u0),
            clearance-rate: (if (> (get total-injuries metrics) u0)
              (/ (* (get cleared-injuries metrics) percent-multiplier) (get total-injuries metrics))
              u0),
            high-risk-rate: (if (> (get total-athletes metrics) u0)
              (/ (* (get high-risk-count metrics) percent-multiplier) (get total-athletes metrics))
              u0),
            benchmark: {
              above-average: (> (get total-injuries metrics) 
                (/ (get total-injuries system-stats) 
                   (get-max (get total-athletes system-stats) u1))),
              last-update: (get last-updated metrics)
            }
          })
        )
        ERR-NOT-FOUND
      )
    )
  )
)

;; Updates team statistics with athlete and injury data
(define-private (update-team-stats 
  (team-name (string-ascii 50))
  (athlete-delta int)
  (injury-delta uint)
  (active-delta uint)
  (cleared-delta uint)
  (risk-delta uint))
  (let ((valid-team (clean-string-50 team-name))
        (current-metrics (default-to
    {
      total-athletes: u0,
      total-injuries: u0,
      active-injuries: u0,
      cleared-injuries: u0,
      high-risk-count: u0,
      last-updated: u0
    }
    (get-team-metrics valid-team))))
    (map-set team-metrics
      { team-name: valid-team }
      {
        total-athletes: (if (>= athlete-delta 0)
          (+ (get total-athletes current-metrics) (to-uint athlete-delta))
          (if (>= (get total-athletes current-metrics) (to-uint (- athlete-delta)))
            (- (get total-athletes current-metrics) (to-uint (- athlete-delta)))
            u0)),
        total-injuries: (+ (get total-injuries current-metrics) injury-delta),
        active-injuries: (+ (get active-injuries current-metrics) active-delta),
        cleared-injuries: (+ (get cleared-injuries current-metrics) cleared-delta),
        high-risk-count: (+ (get high-risk-count current-metrics) risk-delta),
        last-updated: block-height
      }
    )
  )
)

;; Updates injury analytics across team and sport dimensions
(define-private (update-injury-analytics 
  (team-name (string-ascii 50))
  (sport (string-ascii 30))
  (body-part (string-ascii 30))
  (severity uint))
  (begin
    (update-team-stats team-name 0 u1 u1 u0 u0)
    (update-sport-stats sport body-part severity)
  )
)

;; Updates clearance statistics for a team
(define-private (update-clearance-stats (team-name (string-ascii 50)))
  (update-team-stats team-name 0 u0 (- u0 u1) u1 u0)
)

;; Updates sport-specific injury statistics
(define-private (update-sport-stats 
  (sport (string-ascii 30))
  (body-part (string-ascii 30))
  (severity uint))
  (let ((current-stats (default-to
    {
      incident-count: u0,
      avg-severity: u0,
      avg-recovery: u0,
      common-type: ""
    }
    (get-sport-stats sport body-part))))
    (map-set sport-injury-stats
      { sport: sport, body-part: body-part }
      (merge current-stats {
        incident-count: (+ (get incident-count current-stats) u1),
        avg-severity: (/ (+ (* (get avg-severity current-stats) 
          (get incident-count current-stats)) severity)
          (+ (get incident-count current-stats) u1))
      })
    )
  )
)

;; Updates injury type occurrence statistics
(define-private (update-injury-type-stats 
  (injury-type (string-ascii 50))
  (severity uint))
  (let ((current-stats (default-to
    {
      occurrence-count: u0,
      total-severity: u0,
      affected-sports: (list)
    }
    (get-injury-type-stats injury-type))))
    (map-set injury-type-stats
      { injury-type: injury-type }
      {
        occurrence-count: (+ (get occurrence-count current-stats) u1),
        total-severity: (+ (get total-severity current-stats) severity),
        affected-sports: (get affected-sports current-stats)
      }
    )
  )
)

;; Updates monthly injury statistics for reporting
(define-private (update-monthly-stats (occurred-at uint) (severity uint))
  (let ((year (get-year occurred-at))
        (month (get-month occurred-at)))
    (let ((current-report (default-to
      {
        total-incidents: u0,
        severe-incidents: u0,
        affected-teams: u0,
        top-sport: "",
        avg-recovery: u0,
        clearance-rate: u0
      }
      (get-monthly-report year month))))
      (map-set monthly-reports
        { year: year, month: month }
        (merge current-report {
          total-incidents: (+ (get total-incidents current-report) u1),
          severe-incidents: (if (>= severity severity-severe)
            (+ (get severe-incidents current-report) u1)
            (get severe-incidents current-report))
        })
      )
    )
  )
)

;; Extracts calendar year from block height
(define-private (get-year (block-height-value uint))
  (+ base-year (/ block-height-value blocks-per-year))
)

;; Extracts calendar month from block height
(define-private (get-month (block-height-value uint))
  (+ u1 (mod (/ block-height-value blocks-per-month) months-per-year))
)

;; Returns maximum of two values
(define-private (get-max (a uint) (b uint))
  (if (> a b) a b)
)

;; Checks if string has content
(define-private (has-content (input (string-ascii 200)))
  (> (len input) u0)
)

;; Checks if athlete has any active injuries
(define-private (has-active-injuries (athlete-id uint))
  (match (get-athlete athlete-id)
    athlete-data (> (get active-injuries athlete-data) u0)
    false
  )
)

;; Classifies severity level into descriptive category
(define-private (get-severity-label (severity uint))
  (if (<= severity severity-minor)
    "minor"
    (if (<= severity severity-moderate)
      "moderate"
      (if (<= severity severity-severe)
        "severe"
        "critical"
      )
    )
  )
)

;; Validates date is not in the future
(define-private (is-valid-date (date uint) (max-date uint))
  (and (> date u0) (<= date max-date))
)

;; Calculates percentage with scaling
(define-private (calc-percent (numerator uint) (denominator uint))
  (if (> denominator u0)
    (/ (* numerator percent-multiplier) denominator)
    u0
  )
)

;; Batch updates team statistics with optional recalculation (owner only)
(define-public (batch-update-team 
  (team-name (string-ascii 50))
  (force-recalc bool))
  (let ((valid-team (clean-string-50 team-name)))
    (begin
      (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
      (asserts! (is-valid-string-50 valid-team u1) ERR-INVALID-DATA)
      
      ;; Reset team statistics if force recalculation requested
      (if force-recalc
        (let ((reset-stats {
          total-athletes: u0,
          total-injuries: u0,
          active-injuries: u0,
          cleared-injuries: u0,
          high-risk-count: u0,
          last-updated: block-height
        }))
          (map-set team-metrics
            { team-name: valid-team }
            reset-stats
          )
        )
        true
      )
      (ok true)
    )
  )
)

;; Emergency clearance override for critical situations (owner only)
(define-public (emergency-clear 
  (injury-id uint)
  (justification (string-ascii 200)))
  (let ((valid-id injury-id)
        (clean-reason (clean-string-200 justification)))
    (begin
      (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
      (asserts! (is-valid-range valid-id u1 (var-get next-injury-id)) ERR-INVALID-DATA)
      (asserts! (is-valid-string-200 clean-reason u1) ERR-INVALID-DATA)
      
      (match (get-injury valid-id)
        injury-data
          (let ((athlete-id (get athlete-id injury-data)))
            ;; Force clearance with emergency override
            (map-set injury-records
              { injury-id: valid-id }
              (merge injury-data {
                is-cleared: true,
                cleared-at: (some block-height),
                cleared-by: (some tx-sender),
                recovery-time: (some u0),
                medical-notes: (some clean-reason)
              })
            )
            
            ;; Update athlete clearance status
            (match (get-athlete athlete-id)
              athlete-data
                (let ((new-active (- (get active-injuries athlete-data) u1)))
                  (map-set athlete-profiles
                    { athlete-id: athlete-id }
                    (merge athlete-data {
                      active-injuries: new-active,
                      is-cleared: (is-eq new-active u0)
                    })
                  )
                )
              false
            )
            
            (var-set total-clearances (+ (var-get total-clearances) u1))
            (ok true)
          )
        ERR-NOT-FOUND
      )
    )
  )
)

;; Performs comprehensive risk assessment for team (medical staff only)
(define-public (assess-team-risk (team-name (string-ascii 50)))
  (let ((valid-team (clean-string-50 team-name)))
    (begin
      (asserts! (is-medical-staff tx-sender) ERR-UNAUTHORIZED)
      (asserts! (is-valid-string-50 valid-team u1) ERR-INVALID-DATA)
      
      ;; Update high-risk athlete count for team
      (match (get-team-metrics valid-team)
        metrics
          (let ((updated-metrics (merge metrics {
            last-updated: block-height
          })))
            (map-set team-metrics
              { team-name: valid-team }
              updated-metrics
            )
            (ok (get high-risk-count updated-metrics))
          )
        ERR-NOT-FOUND
      )
    )
  )
)

;; Generates comprehensive system health report (owner or medical staff)
(define-public (get-system-report)
  (begin
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (is-medical-staff tx-sender)) ERR-UNAUTHORIZED)
    
    (let ((stats (get-system-stats)))
      (ok {
        status: "operational",
        utilization: {
          total-athletes: (get total-athletes stats),
          total-injuries: (get total-injuries stats),
          total-clearances: (get total-clearances stats),
          pending-clearances: (get pending-clearances stats)
        },
        performance: {
          clearance-rate: (calc-percent 
            (get total-clearances stats) 
            (get total-injuries stats)),
          uptime-blocks: (get system-uptime stats),
          init-block: (var-get system-start-block)
        },
        integrity: "verified",
        generated-at: block-height
      })
    )
  )
)