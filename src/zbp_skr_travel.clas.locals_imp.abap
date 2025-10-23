CLASS lsc_zskr_travel DEFINITION INHERITING FROM cl_abap_behavior_saver.

  PROTECTED SECTION.

    METHODS save_modified REDEFINITION.

ENDCLASS.

CLASS lsc_zskr_travel IMPLEMENTATION.

  METHOD save_modified.
  data: travel_log_update type STANDARD TABLE OF /dmo/log_travel,
          final_changes  type STANDARD TABLE OF /dmo/log_travel.
  if update-travel is not initial.

        travel_log_update = CORRESPONDING #( update-travel MAPPING
                                                travel_id = TravelId
         ).

        loop at update-travel ASSIGNING FIELD-SYMBOL(<travel_log_update>).

            ASSIGN travel_log_update[ travel_id = <travel_log_update>-TravelId ]
                to FIELD-SYMBOL(<travel_log_db>).

            get time stamp field <travel_log_db>-created_at.

            if <travel_log_update>-%control-CustomerId = if_abap_behv=>mk-on.

                <travel_log_db>-change_id = cl_system_uuid=>create_uuid_x16_static( ).
                <travel_log_db>-changed_field_name = 'CustomerID'.
                <travel_log_db>-changed_value = <travel_log_update>-CustomerId.
                <travel_log_db>-changing_operation = 'CHANGE'.

                append <travel_log_db> to final_changes.

            ENDIF.

            if <travel_log_update>-%control-AgencyId = if_abap_behv=>mk-on.

                <travel_log_db>-change_id = cl_system_uuid=>create_uuid_x16_static( ).
                <travel_log_db>-changed_field_name = 'AgencyID'.
                <travel_log_db>-changed_value = <travel_log_update>-AgencyId.
                <travel_log_db>-changing_operation = 'CHANGE'.

                append <travel_log_db> to final_changes.

            ENDIF.

        ENDLOOP.

        insert /dmo/log_travel from table @final_changes.

    ENDIF.


  ENDMETHOD.

ENDCLASS.

CLASS lhc_Travel DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Travel RESULT result.

*    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
*      IMPORTING REQUEST requested_authorizations FOR Travel RESULT result.
    METHODS copyTravel FOR MODIFY
      IMPORTING keys FOR ACTION Travel~copyTravel.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Travel RESULT result.
    METHODS calculatefee FOR MODIFY
      IMPORTING keys FOR ACTION travel~calculatefee.

    METHODS totalfeecalculation FOR DETERMINE ON MODIFY
      IMPORTING keys FOR travel~totalfeecalculation.
    METHODS headerdata FOR VALIDATE ON SAVE
      IMPORTING keys FOR travel~headerdata.
    METHODS precheck_create FOR PRECHECK
      IMPORTING entities FOR CREATE travel.

    METHODS precheck_update FOR PRECHECK
      IMPORTING entities FOR UPDATE travel.
    METHODS accepttravel FOR MODIFY
      IMPORTING keys FOR ACTION travel~accepttravel RESULT result.

    METHODS rejecttravel FOR MODIFY
      IMPORTING keys FOR ACTION travel~rejecttravel RESULT result.
    METHODS earlynumbering_cba_Booking FOR NUMBERING
      IMPORTING entities FOR CREATE Travel\_Booking.
    METHODS earlynumbering_create FOR NUMBERING
      IMPORTING entities FOR CREATE Travel.

    TYPES: t_create TYPE TABLE FOR create zskr_travel,
           t_update TYPE TABLE FOR UPDATE zskr_travel,
           t_reported TYPE TABLE FOR REPORTED zskr_travel,
           t_failed TYPE TABLE FOR FAILED zskr_travel.

    METHODS precheck_method
        IMPORTING
            i_create TYPE t_create OPTIONAL
            i_update TYPE t_update OPTIONAL
        EXPORTING
            e_reported TYPE t_reported
            e_failed TYPE t_failed.

ENDCLASS.

CLASS lhc_Travel IMPLEMENTATION.

  METHOD get_instance_authorizations.

    data lt_result LIKE LINE OF result.

    READ ENTITIES OF zskr_travel IN LOCAL MODE
    ENTITY travel
    FIELDS ( travelid OverallStatus )
    WITH CORRESPONDING #( keys )
    RESULT DATA(travel_data)
    FAILED failed.

    LOOP at travel_data INTO DATA(ls_travel).
        if ls_travel-OverallStatus = 'X'.
            DATA(auth) = abap_false.
        ELSE.
            auth = abap_true.
        ENDIF.


    lt_result = VALUE #( Travelid = ls_travel-TravelId
                         %update = cond #( when auth = abap_false
                                                 then if_abap_behv=>auth-unauthorized
                                                 ELSE if_abap_behv=>auth-allowed )
                         %action-copyTravel = cond #( when auth = abap_false
                                                 then if_abap_behv=>auth-unauthorized
                                                 ELSE if_abap_behv=>auth-allowed ) ).
    ENDLOOP.

    APPEND lt_result TO result.

  ENDMETHOD.

*  METHOD get_global_authorizations.
*  ENDMETHOD.

  METHOD earlynumbering_create.

  LOOP AT entities INTO data(ls_entity) where Travelid is not initial.
   APPEND CORRESPONDING #( ls_entity ) to mapped-travel.
  ENDLOOP.

  DATA(lt_entities) = entities.
  DELETE lt_entities WHERE TravelId is not INITIAL.

  try.
      cl_numberrange_runtime=>number_get(
        EXPORTING
          nr_range_nr       = '01'
          object            = conv #( '/DMO/TRAVL' )
          quantity          = conv #( lines( lt_entities ) )
        IMPORTING
          number            = DATA(lv_num)
          returncode        = DATA(lv_returncode)
          returned_quantity = DATA(lv_returned_qty)
      ).
    catch cx_number_ranges into DATA(lv_num_ranges).
    LOOP AT lt_entities INTO ls_entity.
        APPEND VALUE #( %cid = ls_entity-%cid %key = ls_entity-%key %msg = lv_num_ranges ) to reported-travel.
        APPEND VALUE #( %cid = ls_entity-%cid %key = ls_entity-%key ) to failed-travel.
    ENDLOOP.
    exit.
  endtry.

  ASSERT lv_returned_qty = lines( lt_entities ).

  DATA(lv_travelid) = lv_num - lv_returned_qty.

  LOOP AT lt_entities INTO ls_entity.
    lv_travelid = lv_travelid + 1.
    ls_entity-TravelId = lv_travelid.

    APPEND VALUE #( %cid = ls_entity-%cid %key = ls_entity-%key %is_draft = ls_entity-%is_draft ) TO mapped-travel.

  ENDLOOP.


  ENDMETHOD.


  METHOD earlynumbering_cba_Booking.
    DATA lv_max_bookid TYPE /dmo/booking_id.

    READ ENTITIES OF zskr_travel IN LOCAL MODE
    ENTITY Travel by \_booking
    FROM CORRESPONDING #( entities )
    LINK DATA(bookings).

    LOOP AT entities ASSIGNING FIELD-SYMBOL(<travel_grp>) GROUP BY <travel_grp>-travelid.
        LOOP AT bookings INTO DATA(ls_booking) WHERE source-travelid = <travel_grp>-travelid.
            if ls_booking-target-BookingId > lv_max_bookid.
              lv_max_bookid = ls_booking-target-BookingId.
            endif.
        ENDLOOP.
        LOOP AT entities INTO DATA(ls_entity) WHERE travelid = <travel_grp>-travelid.
            LOOP AT ls_entity-%target INTO DATA(ls_target).
                if ls_target-BookingId > lv_max_bookid.
                  lv_max_bookid = ls_target-BookingId.
                endif.
            ENDLOOP.
        ENDLOOP.

        LOOP AT <travel_grp>-%target ASSIGNING FIELD-SYMBOL(<booking>).
            APPEND CORRESPONDING #( <booking> ) to mapped-booking ASSIGNING FIELD-SYMBOL(<book>).
            if <book>-BookingId Is INITIAL.
                <book>-BookingId = lv_max_bookid + 10.
            ENDIF.
            <book>-%is_draft = <travel_grp>-%is_draft.
            ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD copyTravel.
  DATA: travel TYPE TABLE FOR CREATE zskr_travel\\Travel,
          booking TYPE TABLE FOR CREATE zskr_travel\\Travel\_booking,
          booksuppl TYPE TABLE FOR CREATE zskr_travel\\Booking\_booksupp.

    READ TABLE keys with KEY %cid = '' INTO DATA(ls_key).
    ASSERT ls_key is INITIAL.

    READ ENTITIES OF zskr_travel IN LOCAL MODE
    ENTITY Travel
    ALL FIELDS WITH CORRESPONDING #( keys )
    RESULT DATA(travel_read)
    FAILED failed.

    READ ENTITIES OF zskr_travel IN LOCAL MODE
    ENTITY Travel by \_booking
    ALL FIELDS WITH CORRESPONDING #( travel_read )
    RESULT DATA(Booking_read)
    FAILED failed.

    READ ENTITIES OF zskr_travel IN LOCAL MODE
    ENTITY Booking by \_booksupp
    ALL FIELDS WITH CORRESPONDING #( Booking_read )
    RESULT DATA(Booksuppl_read)
    FAILED failed.

    LOOP AT travel_read INTO DATA(ls_travel).

    APPEND VALUE #( %cid = keys[ %tky = ls_travel-%tky ]-%cid
                    %data = CORRESPONDING #( ls_travel EXCEPT travelid ) ) to travel ASSIGNING FIELD-SYMBOL(<travel>).
     <travel>-OverallStatus = 'O'.

     APPEND VALUE #( %cid_ref = keys[ %tky = ls_travel-%tky ]-%cid )
      to Booking ASSIGNING FIELD-SYMBOL(<booking>).

     LOOP AT Booking_read INTO DATA(ls_booking) WHERE TravelId = ls_travel-TravelId.

        APPEND VALUE #( %cid = keys[ %tky = ls_travel-%tky ]-%cid && ls_booking-BookingId
                        %data = CORRESPONDING #( ls_booking EXCEPT travelid ) )
            to <booking>-%target ASSIGNING FIELD-SYMBOL(<bookings>).
            <bookings>-BookingStatus = 'N'.

        APPEND VALUE #( %cid_ref = keys[ %tky = ls_travel-%tky ]-%cid && ls_booking-BookingId )
            to Booksuppl ASSIGNING FIELD-SYMBOL(<booksuppl>).

             LOOP AT Booksuppl_read INTO DATA(ls_booksuppl) WHERE TravelId = ls_booking-TravelId AND BookingId = ls_booking-BookingId.
                APPEND VALUE #( %cid = keys[ %tky = ls_travel-%tky ]-%cid && ls_booking-BookingId && ls_booksuppl-BookingSupplementId
                                %data = CORRESPONDING #( ls_booksuppl EXCEPT travelid BookingId ) )
                to <booksuppl>-%target.
            ENDLOOP.
     ENDLOOP.
    ENDLOOP.

    MODIFY ENTITIES OF zskr_travel IN LOCAL MODE
    ENTITY Travel
    CREATE FIELDS ( AgencyId CustomerId BeginDate EndDate BookingFee TotalPrice CurrencyCode Description OverallStatus )
    WITH travel
        CREATE by \_booking FIELDS ( BookingId BookingDate CustomerId CarrierId ConnectionId FlightDate FlightPrice CurrencyCode BookingStatus )
        WITH booking
            ENTITY Booking
            CREATE by \_booksupp FIELDS ( BookingSupplementId SupplementId Price CurrencyCode )
            WITH booksuppl
            MAPPED DATA(mapped_data).

    mapped-travel = mapped_data-travel.
  ENDMETHOD.

  METHOD get_instance_features.

    READ ENTITIES OF zskr_travel IN LOCAL MODE
    ENTITY Travel
    FIELDS ( TravelId OverallStatus )
    WITH CORRESPONDING #( keys )
    RESULT DATA(travel_data).

    READ TABLE travel_data into DATA(ls_travel) INDEX 1.
    if ls_travel-OverallStatus = 'X'.
        DATA(allow) = if_abap_behv=>fc-o-disabled.
    ELSE.
        allow = if_abap_behv=>fc-o-enabled.
    ENDIF.

    APPEND VALUE #( %tky = ls_travel-%tky
                    %action-acceptTravel = COND #( WHEN ls_travel-OverallStatus = 'A'
                                                                            then if_abap_behv=>fc-o-disabled
                                                                            else if_abap_behv=>fc-o-enabled )
                    %action-rejectTravel = COND #( WHEN ls_travel-OverallStatus = 'X'
                                                                            then if_abap_behv=>fc-o-disabled
                                                                            else if_abap_behv=>fc-o-enabled )
                    %assoc-_booking = allow ) to result.

  ENDMETHOD.

  METHOD calculatefee.

  TYPES: BEGIN OF ty_bookingfee_cal,
             Bookingfee TYPE /dmo/booking_fee,
             currency TYPE /dmo/currency_code,
         END OF ty_bookingfee_cal.
  DATA lt_bookingfee TYPE TABLE of ty_bookingfee_cal.

  READ ENTITIES OF zskr_travel IN LOCAL MODE
  ENTITY Travel
  FIELDS ( BookingFee CurrencyCode )
  WITH CORRESPONDING #( keys )
  RESULT DATA(Travel_data)
  FAILED failed.

  READ ENTITIES OF zskr_travel IN LOCAL MODE
  ENTITY Travel by \_booking
  FIELDS ( FlightPrice CurrencyCode )
  WITH CORRESPONDING #( Travel_data )
  RESULT DATA(Booking_data)
  FAILED failed.

  READ ENTITIES OF zskr_travel IN LOCAL MODE
  ENTITY Booking by \_booksupp
  FIELDS ( Price CurrencyCode )
  WITH CORRESPONDING #( Booking_data )
  RESULT DATA(Booksuppl_data)
  FAILED failed.

  DELETE Travel_data WHERE CurrencyCode is INITIAL.
  DELETE Booking_data WHERE CurrencyCode is INITIAL.
  DELETE Booksuppl_data WHERE CurrencyCode is INITIAL.

  LOOP AT Travel_data ASSIGNING FIELD-SYMBOL(<travel>).
    lt_bookingfee = VALUE #( ( bookingfee = <travel>-BookingFee currency = <travel>-CurrencyCode ) ).
    LOOP AT Booking_data INTO DATA(ls_booking) WHERE TravelId = <travel>-TravelId.
        COLLECT VALUE ty_bookingfee_cal( bookingfee = ls_booking-FlightPrice currency = ls_booking-CurrencyCode ) INTO lt_bookingfee.
        LOOP AT Booksuppl_data INTO DATA(ls_booksuppl) WHERE TravelId = <travel>-TravelId.
            COLLECT VALUE ty_bookingfee_cal( bookingfee = ls_booksuppl-Price currency = ls_booksuppl-CurrencyCode ) INTO lt_bookingfee.
        ENDLOOP.
    ENDLOOP.
    clear <travel>-TotalPrice.
    LOOP AT lt_bookingfee INTO data(bookingfee).
        if bookingfee-currency = <travel>-CurrencyCode.
            <travel>-TotalPrice +=  bookingfee-bookingfee.
        ELSE.
*            /dmo/cl_flight_amdp=>convert_currency(
*              EXPORTING
*                iv_amount               = bookingfee-bookingfee
*                iv_currency_code_source = bookingfee-currency
*                iv_currency_code_target = <travel>-CurrencyCode
*                iv_exchange_rate_date   = cl_abap_context_info=>get_system_date( )
*              IMPORTING
*                ev_amount               = data(lv_bookinngfee)
*            ).
            <travel>-TotalPrice +=  bookingfee-bookingfee.
        ENDIF.
    ENDLOOP.

  ENDLOOP.

  MODIFY ENTITIES OF zskr_travel IN LOCAL MODE
  ENTITY Travel
  UPDATE FIELDS ( totalprice )
  WITH CORRESPONDING #( Travel_data )
  FAILED failed.


  ENDMETHOD.

  METHOD TotalfeeCalculation.

  MODIFY ENTITIES OF zskr_travel IN LOCAL MODE
  ENTITY Travel
  EXECUTE calculatefee
  FROM CORRESPONDING #( keys ).

  ENDMETHOD.

  METHOD headerdata.

  READ ENTITIES OF zskr_travel
  ENTITY Travel
  FIELDS ( CustomerId )
  WITH CORRESPONDING #( keys )
  RESULT DATA(travel_data).

  DATA lt_cust TYPE SORTED TABLE OF /dmo/customer WITH UNIQUE KEY customer_id.

  lt_cust = CORRESPONDING #( travel_data DISCARDING DUPLICATES MAPPING customer_id = CustomerId EXCEPT * ).

  SELECT customer_id
  from /dmo/customer
  FOR ALL ENTRIES IN @lt_cust
  WHERE customer_id = @lt_cust-customer_id
  INto TABLE @data(lt_customers).

  LOOP AT travel_data INTO DATA(ls_travel).
    if ( ls_travel-customerid is INITIAL OR NOT line_exists( lt_customers[ customer_id =  ls_travel-customerid ] ) ).
        APPEND VALUE #( %tky = ls_travel-%tky ) TO failed-travel.
        APPEND VALUE #( %tky = ls_travel-%tky
                        %element-customerid = if_abap_behv=>mk-on
                        %msg = NEW /dmo/cm_flight_messages(
                                          textid                = /dmo/cm_flight_messages=>customer_unkown
                                          customer_id           = ls_travel-CustomerId
                                          severity              = if_abap_behv_message=>severity-error )
                                                            ) TO reported-travel.
    ENDIF.
  ENDLOOP.

  ENDMETHOD.

  METHOD precheck_create.
    precheck_method(
      EXPORTING
        i_create   = entities
*        i_update   =
      IMPORTING
        e_reported = reported-travel
        e_failed   = failed-travel
    ).
  ENDMETHOD.

  METHOD precheck_update.
  precheck_method(
      EXPORTING
*        i_create   = entities
        i_update   = entities
      IMPORTING
        e_reported = reported-travel
        e_failed   = failed-travel
    ).
  ENDMETHOD.

  METHOD precheck_method.

    DATA: entities TYPE t_update,
          operation TYPE if_abap_behv=>t_char01,
          agency TYPE SORTED TABLE OF /dmo/agency WITH UNIQUE KEY agency_id,
          customer TYPE SORTED TABLE OF /dmo/customer WITH UNIQUE KEY customer_id.

    ASSERT NOT ( i_create is INITIAL EQUIV i_update is INITIAL ).

    if i_create is NOT INITIAL.
        entities = CORRESPONDING #( i_create ).
        operation = if_abap_behv=>op-m-create.
    ELSEif i_update is NOT INITIAL.
        entities = CORRESPONDING #( i_update ).
        operation = if_abap_behv=>op-m-update.
    ENDIF.

    agency = CORRESPONDING #( entities DISCARDING DUPLICATES MAPPING agency_id = AgencyId EXCEPT * ).
    customer = CORRESPONDING #( entities DISCARDING DUPLICATES MAPPING customer_id = CustomerId EXCEPT * ).

    SELECT agency_id, country_code
    from /dmo/agency
    FOR ALL ENTRIES IN @agency
    WHERE agency_id = @agency-agency_id
    INTO TABLE @data(lt_agency).

    SELECT customer_id, country_code
    from /dmo/customer
    FOR ALL ENTRIES IN @customer
    WHERE customer_id = @customer-customer_id
    INTO TABLE @data(lt_cust).

    LOOP AT entities INTO DATA(ls_entity).
        READ TABLE lt_agency Into data(ls_agency) WHERE agency_id = ls_entity-AgencyId.
        CHECK sy-subrc = 0.
        READ TABLE lt_cust INTO DATA(ls_cust) WHERE customer_id = ls_entity-CustomerId.
        CHECK sy-subrc = 0.

        if ls_agency-country_code <> ls_cust-country_code.
            APPEND VALUE #( %cid = COND #( WHEN operation = if_abap_behv=>op-m-create THEN ls_entity-%cid_ref )
                            %is_draft = ls_entity-%is_draft
                            %fail-cause = if_abap_behv=>cause-conflict ) TO e_failed.
            APPEND VALUE #( %cid = COND #( WHEN operation = if_abap_behv=>op-m-create THEN ls_entity-%cid_ref )
                            %is_draft = ls_entity-%is_draft
                            %msg = new /dmo/cm_flight_messages( textid = value #( msgid = 'SY'
                                                                                  msgno = 499
                                                                                  attr1 = 'The country codes for agency and customer not matching'
                                                                                 )
                                                                                  agency_id             = ls_entity-AgencyId
                                                                                  customer_id           = ls_entity-CustomerId
                                                                                  severity  = if_abap_behv_message=>severity-error
                                                                                  )
                            %element-agencyid = if_abap_behv=>mk-on ) to e_reported.
        ENDIF.

    ENDLOOP.


  ENDMETHOD.

  METHOD acceptTravel.

    MODIFY ENTITIES OF zskr_travel
    ENTITY Travel
    UPDATE FIELDS ( OverallStatus )
    WITH VALUE #( for key in keys ( %tky = key-%tky
                                    %is_draft = key-%is_draft
                                    OverallStatus = 'A' ) )
    FAILED failed.

    READ ENTITIES OF zskr_travel
    ENTITY Travel
    ALL FIELDS WITH CORRESPONDING #( keys )
    RESULT DATA(lt_travel_data).

    result = VALUE #( FOR travel in lt_travel_data ( %tky = travel-%tky %param = travel ) ).

  ENDMETHOD.

  METHOD rejectTravel.
   MODIFY ENTITIES OF zskr_travel
    ENTITY Travel
    UPDATE FIELDS ( OverallStatus )
    WITH VALUE #( for key in keys ( %tky = key-%tky
                                    %is_draft = key-%is_draft
                                    OverallStatus = 'X' ) )
    FAILED failed.

    READ ENTITIES OF zskr_travel
    ENTITY Travel
    ALL FIELDS WITH CORRESPONDING #( keys )
    RESULT DATA(lt_travel_data).

    result = VALUE #( FOR travel in lt_travel_data ( %tky = travel-%tky %param = travel ) ).
  ENDMETHOD.

ENDCLASS.
