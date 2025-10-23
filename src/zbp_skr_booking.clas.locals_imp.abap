CLASS lhc_booking DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    METHODS earlynumbering_cba_Booksupp FOR NUMBERING
      IMPORTING entities FOR CREATE Booking\_Booksupp.
    METHODS calculateTotalPrice FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Booking~calculateTotalPrice.

ENDCLASS.

CLASS lhc_booking IMPLEMENTATION.

  METHOD earlynumbering_cba_Booksupp.

  DATA lv_max_booksuppid TYPE /dmo/booking_supplement_id.

    READ ENTITIES OF zskr_travel
    ENTITY Booking by \_booksupp
    FROM CORRESPONDING #( entities )
    LINK DATA(Booksuppl).

    LOOP at entities ASSIGNING FIELD-SYMBOL(<entity>)
        GROUP BY ( TravelId = <entity>-TravelId
                   BookingId =  <entity>-BookingId ).
        LOOP AT Booksuppl INTO DATA(ls_booksupp)
            WHERE source-TravelId = <entity>-TravelId and source-BookingId =  <entity>-BookingId.
            if ls_booksupp-target-BookingSupplementId > lv_max_booksuppid.
              lv_max_booksuppid = ls_booksupp-target-BookingSupplementId.
            endif.
        ENDLOOP.
        LOOP AT entities INTO DATA(ls_entity) WHERE travelid = <entity>-travelid and BookingId = <entity>-BookingId.
            LOOP AT ls_entity-%target INTO DATA(ls_target).
                if ls_target-BookingSupplementId > lv_max_booksuppid.
                  lv_max_booksuppid = ls_target-BookingSupplementId.
                endif.
            ENDLOOP.
            LOOP AT ls_entity-%target INTO DATA(ls_target2).
                APPEND CORRESPONDING #( ls_target2 ) to mapped-booksuppl ASSIGNING FIELD-SYMBOL(<booksuppl>).
            if <booksuppl>-BookingSupplementId Is INITIAL.
                <booksuppl>-BookingSupplementId = lv_max_booksuppid + 10.
            ENDIF.
            <booksuppl>-%is_draft = ls_entity-%is_draft.
            ENDLOOP.
        ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD calculateTotalPrice.

    MODIFY ENTITIES OF zskr_travel IN LOCAL MODE
        ENTITY Travel
        EXECUTE calculatefee
        FROM CORRESPONDING #( keys ).

  ENDMETHOD.

ENDCLASS.

*"* use this source file for the definition and implementation of
*"* local helper classes, interface definitions and type
*"* declarations
