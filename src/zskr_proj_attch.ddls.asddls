@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Attachment'
@Metadata.allowExtensions: true
define view entity zskr_proj_attch as projection on ZSKR_ATTACH_I
{
    key TravelId,
    key Id,
    Memo,    
    @EndUserText.label: 'Attachments'
    Attachment,
    Filename,
    Filetype,
    LocalCreatedBy,
    LocalCreatedAt,
    LocalLastChangedBy,
    LocalLastChangedAt,
    LastChangedAt,
    /* Associations */
    _travel: redirected to parent Zskr_proj_travel
}
