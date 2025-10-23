@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection for Travel'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
define root view entity Zskr_proj_travel as projection on ZSKR_TRAVEL
{
    @ObjectModel.text.element: [ 'Description' ]    
    key TravelId,
    @ObjectModel.text.element: [ 'AgencyName' ]
    @Consumption.valueHelpDefinition: [{ 
        entity.name: '/DMO/I_Agency',
        entity.element: 'AgencyID'
     }]
    AgencyId,
    _agency.Name as AgencyName,
    @ObjectModel.text.element: [ 'CustomerName' ]
    @Consumption.valueHelpDefinition: [{ 
        entity.name: '/DMO/I_Customer',
        entity.element: 'CustomerID'
     }]
    CustomerId,
    _customer.FirstName as CustomerName,
    BeginDate,
    EndDate,
    @Semantics.amount.currencyCode: 'CurrencyCode'
    BookingFee,
    @Semantics.amount.currencyCode: 'CurrencyCode'
    TotalPrice,
    CurrencyCode,
    Description,
    @Consumption.valueHelpDefinition: [{ 
        entity.name: '/DMO/I_Overall_Status_VH',
        entity.element: 'OverallStatus'    
     }]
    @ObjectModel.text.element: [ 'StatusText' ]
    OverallStatus,
    CreatedBy,
    CreatedAt,
    LastChangedBy,
    LastChangedAt,
    StatusText,
    Criticality,
    /* Associations */
    _agency,
    _booking: redirected to composition child zskr_proj_booking,
    _Attachment: redirected to composition child zskr_proj_attch,
    _currency,
    _customer,
    _status,
    @ObjectModel.virtualElementCalculatedBy: 'ZCL_VE_CALC_RAP'
    @EndUserText.label: 'CO2 Tax'
    virtual co2tax : abap.int4,
    @ObjectModel.virtualElementCalculatedBy: 'ZCL_VE_CALC_RAP'
    @EndUserText.label: 'Day'
    virtual Dayofflight : abap.char( 10 )
}
