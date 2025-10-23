@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Travel request unmanaged'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory: #S,
    dataClass: #MIXED
}
@Metadata.allowExtensions: true
define root view entity zskr_travel_um as select from /dmo/travel
association[1] to zskr_agency as _agency
on $projection.AgencyId = _agency.AgencyId
association[1] to zskr_customer as _customer
on $projection.CustomerId = _customer.CustomerId
association[1] to I_Currency as _currency
on $projection.CurrencyCode = _currency.Currency
association[1] to /DMO/I_Travel_Status_VH as _travelstatus
on $projection.Status = _travelstatus.TravelStatus
{
    @ObjectModel.text.element: [ 'Description' ]
    key travel_id as TravelId,
    @ObjectModel.text.element: [ 'AgencyName' ]
    @Consumption.valueHelpDefinition: [{ entity: { name: 'zskr_agency' , element: 'AgencyId' }}]
    agency_id as AgencyId,
    _agency.Name as AgencyName,
    @ObjectModel.text.element: [ 'CustomerName' ]
    @Consumption.valueHelpDefinition: [{ entity: { name: 'zskr_customer', element: 'CustomerId' } }]
    customer_id as CustomerId,
    concat(concat(_customer.Title,concat(' ', _customer.FirstName)),concat('',_customer.LastName)) as CustomerName,
    begin_date as BeginDate,
    end_date as EndDate,
    @Semantics.amount.currencyCode: 'CurrencyCode'
    booking_fee as BookingFee,
    @Semantics.amount.currencyCode: 'CurrencyCode'
    total_price as TotalPrice,
    currency_code as CurrencyCode,
    description as Description,
    @Consumption.valueHelpDefinition: [{ entity: { name: '/DMO/I_Travel_Status_VH', element: 'TravelStatus' } }]
    status as Status,
    _travelstatus._Text[Language = $session.system_language].TravelStatus as TravelStatus,
    createdby as Createdby,
    createdat as Createdat,
    lastchangedby as Lastchangedby,
    lastchangedat as Lastchangedat,
    _agency,
    _customer,
    _currency,
    _travelstatus
} 
