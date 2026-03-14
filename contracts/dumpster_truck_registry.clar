;; title: dumpster_truck_registry
;; version: 1.0.0
;; summary: Smart contract for Dumpster Truck Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-map trucks
  { truck-id: uint }
  {
    owner: principal,
    license-plate: (string-ascii 20),
    capacity: uint,
    status: (string-ascii 10),
    registration-block: uint,
    last-service: uint
  }
)

(define-map truck-inspections
  { truck-id: uint, inspection-id: uint }
  {
    inspector: principal,
    passed: bool,
    notes: (string-ascii 100),
    inspection-block: uint
  }
)

(define-data-var next-truck-id uint u1)
(define-data-var total-registered uint u0)

(define-public (register-truck (license-plate (string-ascii 20)) (capacity uint))
  (let
    (
      (truck-id (var-get next-truck-id))
    )
    (if (> capacity u0)
      (begin
        (map-set trucks
          { truck-id: truck-id }
          {
            owner: tx-sender,
            license-plate: license-plate,
            capacity: capacity,
            status: "active",
            registration-block: burn-block-height,
            last-service: burn-block-height
          }
        )
        (var-set next-truck-id (+ truck-id u1))
        (var-set total-registered (+ (var-get total-registered) u1))
        (ok truck-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (update-truck-status (truck-id uint) (new-status (string-ascii 10)))
  (let
    (
      (truck (map-get? trucks { truck-id: truck-id }))
    )
    (match truck
      truck-data
        (if (is-eq (get owner truck-data) tx-sender)
          (begin
            (map-set trucks
              { truck-id: truck-id }
              (merge truck-data { status: new-status })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (log-service (truck-id uint))
  (let
    (
      (truck (map-get? trucks { truck-id: truck-id }))
    )
    (match truck
      truck-data
        (if (is-eq (get owner truck-data) tx-sender)
          (begin
            (map-set trucks
              { truck-id: truck-id }
              (merge truck-data { last-service: burn-block-height })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (submit-inspection (truck-id uint) (inspection-id uint) (passed bool) (notes (string-ascii 100)))
  (let
    (
      (truck (map-get? trucks { truck-id: truck-id }))
    )
    (match truck
      truck-data
        (begin
          (map-set truck-inspections
            { truck-id: truck-id, inspection-id: inspection-id }
            {
              inspector: tx-sender,
              passed: passed,
              notes: notes,
              inspection-block: burn-block-height
            }
          )
          (ok true)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-truck (truck-id uint))
  (map-get? trucks { truck-id: truck-id })
)

(define-read-only (get-inspection (truck-id uint) (inspection-id uint))
  (map-get? truck-inspections { truck-id: truck-id, inspection-id: inspection-id })
)

(define-read-only (get-registry-stats)
  {
    total-trucks: (var-get total-registered),
    next-truck-id: (var-get next-truck-id)
  }
)
