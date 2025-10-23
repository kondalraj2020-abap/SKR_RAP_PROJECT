@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection for booking supp'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
define view entity zskr_proj_booksupp as projection on zskr_booksupp
{
    key TravelId,
    key BookingId,
    key BookingSupplementId,
    SupplementId,
    @Semantics.amount.currencyCode: 'CurrencyCode'
    Price,
    CurrencyCode,
    LastChangedAt,
    /* Associations */
    _booking: redirected to parent zskr_proj_booking,
    _Travel: redirected to Zskr_proj_travel,
    _Product,
    _SupplementText
}    
    
