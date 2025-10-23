@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Travel request using RAP'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZSKR_TRAVEL as select from /dmo/travel_m
composition[0..*] of ZSKR_BOOKING as _booking
composition[0..*] of ZSKR_ATTACH_I as _Attachment
association[1] to /DMO/I_Agency as _agency on
    $projection.AgencyId = _agency.AgencyID
association[1] to /DMO/I_Customer as _customer on
    $projection.CustomerId = _customer.CustomerID
association[1] to I_Currency as _currency on
    $projection.CurrencyCode = _currency.Currency
association[1..1] to /DMO/I_Overall_Status_VH as _status on
    $projection.OverallStatus = _status.OverallStatus
{
    key /dmo/travel_m.travel_id as TravelId,
    /dmo/travel_m.agency_id as AgencyId,
    /dmo/travel_m.customer_id as CustomerId,
    /dmo/travel_m.begin_date as BeginDate,
    /dmo/travel_m.end_date as EndDate,
    @Semantics.amount.currencyCode: 'CurrencyCode'
    /dmo/travel_m.booking_fee as BookingFee,
    @Semantics.amount.currencyCode: 'CurrencyCode'
    /dmo/travel_m.total_price as TotalPrice,
    /dmo/travel_m.currency_code as CurrencyCode,
    /dmo/travel_m.description as Description,
    /dmo/travel_m.overall_status as OverallStatus,
    @Semantics.user.createdBy: true
    /dmo/travel_m.created_by as CreatedBy,
    @Semantics.systemDateTime.createdAt: true
    /dmo/travel_m.created_at as CreatedAt,
    @Semantics.user.lastChangedBy: true
    /dmo/travel_m.last_changed_by as LastChangedBy,
    @Semantics.systemDateTime.lastChangedAt: true    
    /dmo/travel_m.last_changed_at as LastChangedAt,
    case overall_status
        when 'O' then 'Open'
        when 'A' then 'Approved'
        when 'R' then 'Rejected'
        when 'X' then 'Cancelled'
    end as StatusText,
    case overall_status
        when 'O' then 2
        when 'A' then 3
        when 'R' then 1
        when 'X' then 1
    end as Criticality,
    _booking,
    _Attachment,
    _agency,
    _customer,
    _currency,
    _status
}
