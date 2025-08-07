;; Vehicle Auction Coordination Contract
;; Manages auctions of abandoned and unclaimed vehicles

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-AUCTION-NOT-FOUND (err u401))
(define-constant ERR-AUCTION-ENDED (err u402))
(define-constant ERR-BID-TOO-LOW (err u403))
(define-constant ERR-AUCTION-NOT-ENDED (err u404))
(define-constant ERR-INVALID-INPUT (err u405))
(define-constant ERR-ALREADY-FINALIZED (err u406))

;; Data Variables
(define-data-var auction-counter uint u0)
(define-data-var minimum-bid-increment uint u10000) ;; 0.01 STX in microSTX
(define-data-var auction-duration uint u1008) ;; 7 days in blocks (assuming 144 blocks/day)

;; Data Maps
(define-map auctions
  { auction-id: uint }
  {
    vehicle-id: (string-ascii 50),
    impound-id: uint,
    start-date: uint,
    end-date: uint,
    starting-bid: uint,
    current-bid: uint,
    highest-bidder: (optional principal),
    status: (string-ascii 20),
    reserve-met: bool,
    total-bids: uint
  }
)

(define-map auction-bids
  { auction-id: uint, bid-id: uint }
  {
    bidder: principal,
    amount: uint,
    timestamp: uint,
    active: bool
  }
)

(define-map bidder-history
  { bidder: principal, auction-id: uint }
  {
    total-bids: uint,
    highest-bid: uint,
    won: bool
  }
)

(define-map auction-results
  { auction-id: uint }
  {
    winner: principal,
    winning-bid: uint,
    fees-collected: uint,
    proceeds-distributed: uint,
    finalization-date: uint
  }
)

(define-map authorized-auctioneers
  { auctioneer: principal }
  { authorized: bool, commission-rate: uint }
)

;; Read-only functions
(define-read-only (get-auction (auction-id uint))
  (map-get? auctions { auction-id: auction-id })
)

(define-read-only (get-auction-bid (auction-id uint) (bid-id uint))
  (map-get? auction-bids { auction-id: auction-id, bid-id: bid-id })
)

(define-read-only (get-bidder-history (bidder principal) (auction-id uint))
  (map-get? bidder-history { bidder: bidder, auction-id: auction-id })
)

(define-read-only (is-auction-active (auction-id uint))
  (match (get-auction auction-id)
    auction-data
    (and
      (is-eq (get status auction-data) "active")
      (< block-height (get end-date auction-data))
    )
    false
  )
)

(define-read-only (get-minimum-bid (auction-id uint))
  (match (get-auction auction-id)
    auction-data
    (let (
      (current-bid (get current-bid auction-data))
      (increment (var-get minimum-bid-increment))
    )
      (ok (+ current-bid increment))
    )
    ERR-AUCTION-NOT-FOUND
  )
)

(define-read-only (get-auction-result (auction-id uint))
  (map-get? auction-results { auction-id: auction-id })
)

(define-read-only (is-auctioneer-authorized (auctioneer principal))
  (default-to false (get authorized (map-get? authorized-auctioneers { auctioneer: auctioneer })))
)

;; Public functions
(define-public (create-auction
  (vehicle-id (string-ascii 50))
  (impound-id uint)
  (starting-bid uint)
  (reserve-price uint)
)
  (let (
    (current-counter (var-get auction-counter))
    (new-auction-id (+ current-counter u1))
    (start-date block-height)
    (end-date (+ start-date (var-get auction-duration)))
  )
    (asserts! (is-auctioneer-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> starting-bid u0) ERR-INVALID-INPUT)
    (asserts! (> (len vehicle-id) u0) ERR-INVALID-INPUT)

    (map-set auctions
      { auction-id: new-auction-id }
      {
        vehicle-id: vehicle-id,
        impound-id: impound-id,
        start-date: start-date,
        end-date: end-date,
        starting-bid: starting-bid,
        current-bid: starting-bid,
        highest-bidder: none,
        status: "active",
        reserve-met: (<= reserve-price starting-bid),
        total-bids: u0
      }
    )

    (var-set auction-counter new-auction-id)
    (ok new-auction-id)
  )
)

(define-public (place-bid (auction-id uint) (bid-amount uint))
  (let (
    (auction-data (unwrap! (get-auction auction-id) ERR-AUCTION-NOT-FOUND))
    (minimum-bid (unwrap! (get-minimum-bid auction-id) ERR-AUCTION-NOT-FOUND))
    (current-bids (get total-bids auction-data))
    (new-bid-id (+ current-bids u1))
  )
    (asserts! (is-auction-active auction-id) ERR-AUCTION-ENDED)
    (asserts! (>= bid-amount minimum-bid) ERR-BID-TOO-LOW)

    ;; Record the bid
    (map-set auction-bids
      { auction-id: auction-id, bid-id: new-bid-id }
      {
        bidder: tx-sender,
        amount: bid-amount,
        timestamp: block-height,
        active: true
      }
    )

    ;; Update auction with new highest bid
    (map-set auctions
      { auction-id: auction-id }
      (merge auction-data {
        current-bid: bid-amount,
        highest-bidder: (some tx-sender),
        total-bids: new-bid-id
      })
    )

    ;; Update bidder history
    (let (
      (existing-history (default-to
        { total-bids: u0, highest-bid: u0, won: false }
        (get-bidder-history tx-sender auction-id)
      ))
    )
      (map-set bidder-history
        { bidder: tx-sender, auction-id: auction-id }
        {
          total-bids: (+ (get total-bids existing-history) u1),
          highest-bid: (if (> bid-amount (get highest-bid existing-history)) bid-amount (get highest-bid existing-history)),
          won: false
        }
      )
    )

    (ok new-bid-id)
  )
)

(define-public (end-auction (auction-id uint))
  (let (
    (auction-data (unwrap! (get-auction auction-id) ERR-AUCTION-NOT-FOUND))
  )
    (asserts! (is-auctioneer-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status auction-data) "active") ERR-AUCTION-ENDED)
    (asserts! (>= block-height (get end-date auction-data)) ERR-AUCTION-NOT-ENDED)

    (map-set auctions
      { auction-id: auction-id }
      (merge auction-data { status: "ended" })
    )

    (ok true)
  )
)

(define-public (finalize-auction (auction-id uint))
  (let (
    (auction-data (unwrap! (get-auction auction-id) ERR-AUCTION-NOT-FOUND))
    (winner (get highest-bidder auction-data))
    (winning-bid (get current-bid auction-data))
    (commission-rate (default-to u500 (get commission-rate (map-get? authorized-auctioneers { auctioneer: tx-sender }))))
    (commission-fee (/ (* winning-bid commission-rate) u10000))
    (net-proceeds (- winning-bid commission-fee))
  )
    (asserts! (is-auctioneer-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status auction-data) "ended") ERR-AUCTION-NOT-ENDED)
    (asserts! (is-none (get-auction-result auction-id)) ERR-ALREADY-FINALIZED)

    ;; Record auction results
    (map-set auction-results
      { auction-id: auction-id }
      {
        winner: (default-to tx-sender winner),
        winning-bid: winning-bid,
        fees-collected: commission-fee,
        proceeds-distributed: net-proceeds,
        finalization-date: block-height
      }
    )

    ;; Update auction status
    (map-set auctions
      { auction-id: auction-id }
      (merge auction-data { status: "finalized" })
    )

    ;; Update winner's history if there was a winner
    (match winner
      winning-bidder
      (let (
        (winner-history (unwrap! (get-bidder-history winning-bidder auction-id) ERR-AUCTION-NOT-FOUND))
      )
        (map-set bidder-history
          { bidder: winning-bidder, auction-id: auction-id }
          (merge winner-history { won: true })
        )
        (ok true)
      )
      (ok true)
    )
  )
)

(define-public (authorize-auctioneer (auctioneer principal) (commission-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= commission-rate u1000) ERR-INVALID-INPUT) ;; Max 10% commission

    (map-set authorized-auctioneers
      { auctioneer: auctioneer }
      { authorized: true, commission-rate: commission-rate }
    )

    (ok true)
  )
)

(define-public (revoke-auctioneer (auctioneer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set authorized-auctioneers
      { auctioneer: auctioneer }
      { authorized: false, commission-rate: u0 }
    )

    (ok true)
  )
)

(define-public (extend-auction (auction-id uint) (additional-blocks uint))
  (let (
    (auction-data (unwrap! (get-auction auction-id) ERR-AUCTION-NOT-FOUND))
    (new-end-date (+ (get end-date auction-data) additional-blocks))
  )
    (asserts! (is-auctioneer-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status auction-data) "active") ERR-AUCTION-ENDED)
    (asserts! (> additional-blocks u0) ERR-INVALID-INPUT)

    (map-set auctions
      { auction-id: auction-id }
      (merge auction-data { end-date: new-end-date })
    )

    (ok new-end-date)
  )
)

(define-public (update-auction-duration (new-duration uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> new-duration u0) ERR-INVALID-INPUT)
    (var-set auction-duration new-duration)
    (ok true)
  )
)
