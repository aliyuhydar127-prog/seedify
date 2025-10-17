;; Seed Registry Contract
;; Manages seed varieties, batches, producers, and genetic lineage tracking

;; Constants
(define-constant ERR-NOT-AUTHORIZED u500)
(define-constant ERR-VARIETY-NOT-FOUND u501)
(define-constant ERR-PRODUCER-NOT-FOUND u502)
(define-constant ERR-BATCH-NOT-FOUND u503)
(define-constant ERR-ALREADY-EXISTS u504)
(define-constant ERR-INVALID-PARAMETERS u505)
(define-constant ERR-INVALID-VARIETY-TYPE u506)
(define-constant ERR-INVALID-TEST-TYPE u507)
(define-constant ERR-INSUFFICIENT-QUALITY u508)
(define-constant ERR-BATCH-EXPIRED u509)

(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-GERMINATION-RATE u50) ;; 50% minimum
(define-constant MAX-BATCH-AGE-BLOCKS u52560) ;; ~1 year in blocks

;; Seed variety types
(define-constant VARIETY-HEIRLOOM "heirloom")
(define-constant VARIETY-HYBRID "hybrid")
(define-constant VARIETY-OPEN-POLLINATED "open-pollinated")
(define-constant VARIETY-GMO "gmo")

;; Seed categories
(define-constant CATEGORY-VEGETABLE "vegetable")
(define-constant CATEGORY-GRAIN "grain")
(define-constant CATEGORY-FLOWER "flower")
(define-constant CATEGORY-HERB "herb")
(define-constant CATEGORY-TREE "tree")
(define-constant CATEGORY-GRASS "grass")

;; Test types
(define-constant TEST-GERMINATION "germination")
(define-constant TEST-PURITY "purity")
(define-constant TEST-MOISTURE "moisture")
(define-constant TEST-GENETIC "genetic")
(define-constant TEST-DISEASE "disease")

;; Seed producers registry
(define-map seed-producers
  { producer-id: principal }
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    license-number: (string-ascii 50),
    specialization: (string-ascii 100),
    is-verified: bool,
    certification-date: uint,
    total-varieties: uint,
    quality-score: uint,
    registration-date: uint
  }
)

;; Seed varieties registry
(define-map seed-varieties
  { variety-id: (string-ascii 64) }
  {
    name: (string-ascii 150),
    scientific-name: (string-ascii 150),
    variety-type: (string-ascii 20),
    category: (string-ascii 20),
    producer: principal,
    parent-varieties: (string-ascii 200),
    characteristics: (string-ascii 300),
    maturity-days: uint,
    registration-date: uint,
    is-active: bool,
    genetic-hash: (buff 32)
  }
)

;; Seed batches
(define-map seed-batches
  { batch-id: (string-ascii 64) }
  {
    variety-id: (string-ascii 64),
    producer: principal,
    production-date: uint,
    quantity-kg: uint,
    lot-number: (string-ascii 50),
    harvest-location: (string-ascii 100),
    processing-method: (string-ascii 100),
    storage-conditions: (string-ascii 100),
    expiry-date: uint,
    is-available: bool
  }
)

;; Test results for seed batches
(define-map seed-test-results
  { batch-id: (string-ascii 64), test-type: (string-ascii 20) }
  {
    result-value: uint,
    test-date: uint,
    testing-lab: (string-ascii 100),
    test-method: (string-ascii 100),
    pass-status: bool,
    notes: (string-ascii 200),
    certifier-signature: (buff 33)
  }
)

;; Genetic lineage tracking
(define-map genetic-lineage
  { variety-id: (string-ascii 64) }
  {
    generation: uint,
    parent-male: (string-ascii 64),
    parent-female: (string-ascii 64),
    breeding-method: (string-ascii 50),
    selection-criteria: (string-ascii 200),
    breeder: principal,
    breeding-date: uint,
    stability-data: (string-ascii 300)
  }
)

;; Seed movement tracking
(define-map seed-movements
  { movement-id: uint }
  {
    batch-id: (string-ascii 64),
    from-location: (string-ascii 100),
    to-location: (string-ascii 100),
    quantity-moved: uint,
    movement-date: uint,
    transport-method: (string-ascii 50),
    receiving-party: principal,
    movement-purpose: (string-ascii 100)
  }
)

;; Quality metrics per variety
(define-map variety-quality-metrics
  { variety-id: (string-ascii 64) }
  {
    average-germination: uint,
    average-purity: uint,
    average-vigor: uint,
    disease-resistance-score: uint,
    yield-potential: uint,
    stress-tolerance: uint,
    last-updated: uint,
    total-tests: uint
  }
)

;; Producer performance tracking
(define-map producer-performance
  { producer-id: principal }
  {
    total-batches-produced: uint,
    average-quality-score: uint,
    successful-certifications: uint,
    failed-certifications: uint,
    customer-satisfaction: uint,
    compliance-score: uint,
    last-audit-date: uint
  }
)

;; Global system counters
(define-data-var movement-counter uint u0)
(define-data-var total-varieties uint u0)
(define-data-var total-producers uint u0)
(define-data-var total-batches uint u0)
(define-data-var total-tests uint u0)

;; System settings
(define-data-var system-active bool true)
(define-data-var min-quality-threshold uint u75)

;; Private helper functions
(define-private (increment-movement-counter)
  (begin
    (var-set movement-counter (+ (var-get movement-counter) u1))
    (var-get movement-counter)
  )
)

(define-private (is-valid-variety-type (variety-type (string-ascii 20)))
  (or 
    (is-eq variety-type VARIETY-HEIRLOOM)
    (or (is-eq variety-type VARIETY-HYBRID)
    (or (is-eq variety-type VARIETY-OPEN-POLLINATED)
        (is-eq variety-type VARIETY-GMO))))
)

(define-private (is-valid-category (category (string-ascii 20)))
  (or 
    (is-eq category CATEGORY-VEGETABLE)
    (or (is-eq category CATEGORY-GRAIN)
    (or (is-eq category CATEGORY-FLOWER)
    (or (is-eq category CATEGORY-HERB)
    (or (is-eq category CATEGORY-TREE)
        (is-eq category CATEGORY-GRASS))))))
)

(define-private (is-valid-test-type (test-type (string-ascii 20)))
  (or 
    (is-eq test-type TEST-GERMINATION)
    (or (is-eq test-type TEST-PURITY)
    (or (is-eq test-type TEST-MOISTURE)
    (or (is-eq test-type TEST-GENETIC)
        (is-eq test-type TEST-DISEASE)))))
)

(define-private (calculate-quality-score (germination uint) (purity uint) (vigor uint))
  (/ (+ germination purity vigor) u3)
)

(define-private (is-batch-expired (batch-id (string-ascii 64)))
  (match (map-get? seed-batches { batch-id: batch-id })
    batch (> stacks-block-height (get expiry-date batch))
    true)
)

(define-private (update-variety-quality-metrics (variety-id (string-ascii 64)) (test-type (string-ascii 20)) (test-value uint))
  (match (map-get? variety-quality-metrics { variety-id: variety-id })
    existing-metrics
      (let
        (
          (new-total-tests (+ (get total-tests existing-metrics) u1))
        )
        (map-set variety-quality-metrics
          { variety-id: variety-id }
          (merge existing-metrics
                 {
                   average-germination: (if (is-eq test-type TEST-GERMINATION)
                                         (/ (+ (* (get average-germination existing-metrics) (get total-tests existing-metrics)) test-value) new-total-tests)
                                         (get average-germination existing-metrics)),
                   average-purity: (if (is-eq test-type TEST-PURITY)
                                    (/ (+ (* (get average-purity existing-metrics) (get total-tests existing-metrics)) test-value) new-total-tests)
                                    (get average-purity existing-metrics)),
                   total-tests: new-total-tests,
                   last-updated: stacks-block-height
                 }))
        true
      )
    ;; Create new metrics entry
    (map-set variety-quality-metrics
      { variety-id: variety-id }
      {
        average-germination: (if (is-eq test-type TEST-GERMINATION) test-value u0),
        average-purity: (if (is-eq test-type TEST-PURITY) test-value u0),
        average-vigor: u0,
        disease-resistance-score: u0,
        yield-potential: u0,
        stress-tolerance: u0,
        last-updated: stacks-block-height,
        total-tests: u1
      })
  )
)

;; Public functions

;; Register seed producer
(define-public (register-producer (name (string-ascii 100)) (location (string-ascii 100)) (license-number (string-ascii 50)) (specialization (string-ascii 100)))
  (let
    (
      (producer tx-sender)
    )
    (asserts! (var-get system-active) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-none (map-get? seed-producers { producer-id: producer })) (err ERR-ALREADY-EXISTS))
    
    (map-set seed-producers
      { producer-id: producer }
      {
        name: name,
        location: location,
        license-number: license-number,
        specialization: specialization,
        is-verified: false,
        certification-date: u0,
        total-varieties: u0,
        quality-score: u0,
        registration-date: stacks-block-height
      }
    )
    
    (var-set total-producers (+ (var-get total-producers) u1))
    (ok producer)
  )
)

;; Verify producer (admin function)
(define-public (verify-producer (producer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-some (map-get? seed-producers { producer-id: producer })) (err ERR-PRODUCER-NOT-FOUND))
    
    (map-set seed-producers
      { producer-id: producer }
      (merge (unwrap-panic (map-get? seed-producers { producer-id: producer }))
             { is-verified: true, certification-date: stacks-block-height })
    )
    (ok true)
  )
)

;; Register seed variety
(define-public (register-seed-variety 
  (variety-id (string-ascii 64))
  (name (string-ascii 150))
  (scientific-name (string-ascii 150))
  (variety-type (string-ascii 20))
  (category (string-ascii 20))
  (parent-varieties (string-ascii 200))
  (characteristics (string-ascii 300))
  (maturity-days uint)
  (genetic-hash (buff 32))
)
  (let
    (
      (producer tx-sender)
    )
    (asserts! (var-get system-active) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-some (map-get? seed-producers { producer-id: producer })) (err ERR-PRODUCER-NOT-FOUND))
    (asserts! (get is-verified (unwrap-panic (map-get? seed-producers { producer-id: producer }))) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-valid-variety-type variety-type) (err ERR-INVALID-VARIETY-TYPE))
    (asserts! (is-valid-category category) (err ERR-INVALID-PARAMETERS))
    (asserts! (is-none (map-get? seed-varieties { variety-id: variety-id })) (err ERR-ALREADY-EXISTS))
    (asserts! (> maturity-days u0) (err ERR-INVALID-PARAMETERS))
    
    (map-set seed-varieties
      { variety-id: variety-id }
      {
        name: name,
        scientific-name: scientific-name,
        variety-type: variety-type,
        category: category,
        producer: producer,
        parent-varieties: parent-varieties,
        characteristics: characteristics,
        maturity-days: maturity-days,
        registration-date: stacks-block-height,
        is-active: true,
        genetic-hash: genetic-hash
      }
    )
    
    ;; Update producer variety count
    (map-set seed-producers
      { producer-id: producer }
      (merge (unwrap-panic (map-get? seed-producers { producer-id: producer }))
             { total-varieties: (+ (get total-varieties (unwrap-panic (map-get? seed-producers { producer-id: producer }))) u1) })
    )
    
    (var-set total-varieties (+ (var-get total-varieties) u1))
    (ok variety-id)
  )
)

;; Create seed batch
(define-public (create-seed-batch 
  (batch-id (string-ascii 64))
  (variety-id (string-ascii 64))
  (quantity-kg uint)
  (lot-number (string-ascii 50))
  (harvest-location (string-ascii 100))
  (processing-method (string-ascii 100))
  (storage-conditions (string-ascii 100))
  (shelf-life-blocks uint)
)
  (let
    (
      (producer tx-sender)
    )
    (asserts! (var-get system-active) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-some (map-get? seed-varieties { variety-id: variety-id })) (err ERR-VARIETY-NOT-FOUND))
    (asserts! (is-eq producer (get producer (unwrap-panic (map-get? seed-varieties { variety-id: variety-id })))) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-none (map-get? seed-batches { batch-id: batch-id })) (err ERR-ALREADY-EXISTS))
    (asserts! (> quantity-kg u0) (err ERR-INVALID-PARAMETERS))
    
    (map-set seed-batches
      { batch-id: batch-id }
      {
        variety-id: variety-id,
        producer: producer,
        production-date: stacks-block-height,
        quantity-kg: quantity-kg,
        lot-number: lot-number,
        harvest-location: harvest-location,
        processing-method: processing-method,
        storage-conditions: storage-conditions,
        expiry-date: (+ stacks-block-height shelf-life-blocks),
        is-available: true
      }
    )
    
    (var-set total-batches (+ (var-get total-batches) u1))
    (ok batch-id)
  )
)

;; Record test results
(define-public (record-test-results 
  (batch-id (string-ascii 64))
  (test-type (string-ascii 20))
  (result-value uint)
  (testing-lab (string-ascii 100))
  (test-method (string-ascii 100))
  (notes (string-ascii 200))
  (certifier-signature (buff 33))
)
  (let
    (
      (batch (unwrap! (map-get? seed-batches { batch-id: batch-id }) (err ERR-BATCH-NOT-FOUND)))
      (pass-status (if (is-eq test-type TEST-GERMINATION)
                     (>= result-value MIN-GERMINATION-RATE)
                     (>= result-value (var-get min-quality-threshold))))
    )
    (asserts! (var-get system-active) (err ERR-NOT-AUTHORIZED))
    (asserts! (is-valid-test-type test-type) (err ERR-INVALID-TEST-TYPE))
    (asserts! (not (is-batch-expired batch-id)) (err ERR-BATCH-EXPIRED))
    (asserts! (<= result-value u100) (err ERR-INVALID-PARAMETERS))
    
    (map-set seed-test-results
      { batch-id: batch-id, test-type: test-type }
      {
        result-value: result-value,
        test-date: stacks-block-height,
        testing-lab: testing-lab,
        test-method: test-method,
        pass-status: pass-status,
        notes: notes,
        certifier-signature: certifier-signature
      }
    )
    
    ;; Update variety quality metrics
    (update-variety-quality-metrics (get variety-id batch) test-type result-value)
    
    (var-set total-tests (+ (var-get total-tests) u1))
    (ok pass-status)
  )
)

;; Record genetic lineage
(define-public (record-genetic-lineage 
  (variety-id (string-ascii 64))
  (generation uint)
  (parent-male (string-ascii 64))
  (parent-female (string-ascii 64))
  (breeding-method (string-ascii 50))
  (selection-criteria (string-ascii 200))
  (stability-data (string-ascii 300))
)
  (let
    (
      (variety (unwrap! (map-get? seed-varieties { variety-id: variety-id }) (err ERR-VARIETY-NOT-FOUND)))
    )
    (asserts! (is-eq tx-sender (get producer variety)) (err ERR-NOT-AUTHORIZED))
    (asserts! (> generation u0) (err ERR-INVALID-PARAMETERS))
    
    (map-set genetic-lineage
      { variety-id: variety-id }
      {
        generation: generation,
        parent-male: parent-male,
        parent-female: parent-female,
        breeding-method: breeding-method,
        selection-criteria: selection-criteria,
        breeder: tx-sender,
        breeding-date: stacks-block-height,
        stability-data: stability-data
      }
    )
    
    (ok true)
  )
)

;; Track seed movement
(define-public (track-seed-movement 
  (batch-id (string-ascii 64))
  (from-location (string-ascii 100))
  (to-location (string-ascii 100))
  (quantity-moved uint)
  (transport-method (string-ascii 50))
  (receiving-party principal)
  (movement-purpose (string-ascii 100))
)
  (let
    (
      (movement-id (increment-movement-counter))
      (batch (unwrap! (map-get? seed-batches { batch-id: batch-id }) (err ERR-BATCH-NOT-FOUND)))
    )
    (asserts! (is-eq tx-sender (get producer batch)) (err ERR-NOT-AUTHORIZED))
    (asserts! (> quantity-moved u0) (err ERR-INVALID-PARAMETERS))
    (asserts! (<= quantity-moved (get quantity-kg batch)) (err ERR-INVALID-PARAMETERS))
    
    (map-set seed-movements
      { movement-id: movement-id }
      {
        batch-id: batch-id,
        from-location: from-location,
        to-location: to-location,
        quantity-moved: quantity-moved,
        movement-date: stacks-block-height,
        transport-method: transport-method,
        receiving-party: receiving-party,
        movement-purpose: movement-purpose
      }
    )
    
    (ok movement-id)
  )
)

;; Update batch availability
(define-public (update-batch-availability (batch-id (string-ascii 64)) (available bool))
  (let
    (
      (batch (unwrap! (map-get? seed-batches { batch-id: batch-id }) (err ERR-BATCH-NOT-FOUND)))
    )
    (asserts! (is-eq tx-sender (get producer batch)) (err ERR-NOT-AUTHORIZED))
    
    (map-set seed-batches
      { batch-id: batch-id }
      (merge batch { is-available: available })
    )
    
    (ok available)
  )
)

;; Read-only functions

(define-read-only (get-producer (producer-id principal))
  (map-get? seed-producers { producer-id: producer-id })
)

(define-read-only (get-seed-variety (variety-id (string-ascii 64)))
  (map-get? seed-varieties { variety-id: variety-id })
)

(define-read-only (get-seed-batch (batch-id (string-ascii 64)))
  (map-get? seed-batches { batch-id: batch-id })
)

(define-read-only (get-test-results (batch-id (string-ascii 64)) (test-type (string-ascii 20)))
  (map-get? seed-test-results { batch-id: batch-id, test-type: test-type })
)

(define-read-only (get-genetic-lineage (variety-id (string-ascii 64)))
  (map-get? genetic-lineage { variety-id: variety-id })
)

(define-read-only (get-seed-movement (movement-id uint))
  (map-get? seed-movements { movement-id: movement-id })
)

(define-read-only (get-variety-quality-metrics (variety-id (string-ascii 64)))
  (map-get? variety-quality-metrics { variety-id: variety-id })
)

(define-read-only (get-producer-performance (producer-id principal))
  (map-get? producer-performance { producer-id: producer-id })
)

(define-read-only (get-system-stats)
  {
    total-varieties: (var-get total-varieties),
    total-producers: (var-get total-producers),
    total-batches: (var-get total-batches),
    total-tests: (var-get total-tests),
    total-movements: (var-get movement-counter),
    system-active: (var-get system-active)
  }
)

(define-read-only (verify-batch-quality (batch-id (string-ascii 64)))
  (let
    (
      (germination-test (map-get? seed-test-results { batch-id: batch-id, test-type: TEST-GERMINATION }))
      (purity-test (map-get? seed-test-results { batch-id: batch-id, test-type: TEST-PURITY }))
    )
    {
      has-germination-test: (is-some germination-test),
      has-purity-test: (is-some purity-test),
      germination-passed: (if (is-some germination-test) (get pass-status (unwrap-panic germination-test)) false),
      purity-passed: (if (is-some purity-test) (get pass-status (unwrap-panic purity-test)) false),
      batch-expired: (is-batch-expired batch-id)
    }
  )
)

(define-read-only (check-variety-authenticity (variety-id (string-ascii 64)) (genetic-hash (buff 32)))
  (match (map-get? seed-varieties { variety-id: variety-id })
    variety (is-eq (get genetic-hash variety) genetic-hash)
    false
  )
)

