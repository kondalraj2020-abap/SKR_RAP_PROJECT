@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Booking using RAP'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZSKR_BOOKING as select from /dmo/booking_m
composition[0..*] of zskr_booksupp as _booksupp
association to parent ZSKR_TRAVEL as _travel on
    $projection.TravelId = _travel.TravelId
association[1..1] to /DMO/I_Customer as _Customer on
    $projection.CustomerId = _Customer.CustomerID
association[1..1] to /DMO/I_Carrier as _Carrier on
    $projection.CarrierId = _Carrier.AirlineID
association[1..1] to /DMO/I_Connection as _Connection on
    $projection.CarrierId = _Connection.AirlineID and
    $projection.ConnectionId = _Connection.ConnectionID
association[1..1] to /DMO/I_Booking_Status_VH as _BookingStatus on
    $projection.BookingStatus = _BookingStatus.BookingStatus      
{
   key /dmo/booking_m.travel_id as TravelId,
   key /dmo/booking_m.booking_id as BookingId,
   /dmo/booking_m.booking_date as BookingDate,
   /dmo/booking_m.customer_id as CustomerId,
   /dmo/booking_m.carrier_id as CarrierId,
   /dmo/booking_m.connection_id as ConnectionId,
   /dmo/booking_m.flight_date as FlightDate,
   @Semantics.amount.currencyCode: 'CurrencyCode'
   /dmo/booking_m.flight_price as FlightPrice,
   /dmo/booking_m.currency_code as CurrencyCode,
   /dmo/booking_m.booking_status as BookingStatus,
   @Semantics.systemDateTime.lastChangedAt: true
   /dmo/booking_m.last_changed_at as LastChangedAt,
   _travel,
   _booksupp,
   _BookingStatus,
   _Customer,
   _Carrier,
   _Connection
}
