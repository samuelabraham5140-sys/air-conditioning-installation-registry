;; title: air_conditioning_installation_registry
;; version: 1.0.0
;; summary: Smart contract for Air Conditioning Installation Registry

(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-INVALID-INPUT (err u400))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant CONTRACT-OWNER tx-sender)

(define-map installations
  { installation-id: uint }
  {
    customer-address: principal,
    location: (string-ascii 100),
    unit-model: (string-ascii 50),
    installation-date: uint,
    technician: (string-ascii 50),
    status: (string-ascii 20),
    warranty-months: uint
  }
)

(define-map technicians
  { technician-id: uint }
  {
    name: (string-ascii 50),
    license-number: (string-ascii 30),
    certified: bool,
    total-installations: uint
  }
)

(define-data-var installation-counter uint u0)
(define-data-var technician-counter uint u0)

(define-public (register-installation
  (location (string-ascii 100))
  (unit-model (string-ascii 50))
  (technician-name (string-ascii 50))
  (warranty-months uint))
  (let ((installation-id (var-get installation-counter)))
    (if (> warranty-months u120)
      (err ERR-INVALID-INPUT)
      (begin
        (map-set installations
          { installation-id: installation-id }
          {
            customer-address: tx-sender,
            location: location,
            unit-model: unit-model,
            installation-date: burn-block-height,
            technician: technician-name,
            status: "completed",
            warranty-months: warranty-months
          }
        )
        (var-set installation-counter (+ installation-id u1))
        (ok installation-id)
      )
    )
  )
)

(define-public (register-technician
  (name (string-ascii 50))
  (license-number (string-ascii 30)))
  (let ((technician-id (var-get technician-counter)))
    (begin
      (map-set technicians
        { technician-id: technician-id }
        {
          name: name,
          license-number: license-number,
          certified: true,
          total-installations: u0
        }
      )
      (var-set technician-counter (+ technician-id u1))
      (ok technician-id)
    )
  )
)

(define-public (update-installation-status
  (installation-id uint)
  (new-status (string-ascii 20)))
  (let ((installation (map-get? installations { installation-id: installation-id })))
    (match installation
      record (begin
        (map-set installations
          { installation-id: installation-id }
          (merge record { status: new-status })
        )
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

(define-public (mark-warranty-claim
  (installation-id uint))
  (let ((installation (map-get? installations { installation-id: installation-id })))
    (match installation
      record (if (is-eq (get customer-address record) tx-sender)
        (begin
          (map-set installations
            { installation-id: installation-id }
            (merge record { status: "warranty-claim" })
          )
          (ok true)
        )
        ERR-UNAUTHORIZED
      )
      ERR-NOT-FOUND
    )
  )
)

(define-read-only (get-installation (installation-id uint))
  (map-get? installations { installation-id: installation-id })
)

(define-read-only (get-technician (technician-id uint))
  (map-get? technicians { technician-id: technician-id })
)

(define-read-only (get-installation-count)
  (ok (var-get installation-counter))
)
