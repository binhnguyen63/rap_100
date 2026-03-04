CLASS LHC_ZRAP100_R_TRAVELTP_14 DEFINITION INHERITING FROM CL_ABAP_BEHAVIOR_HANDLER.
  PRIVATE SECTION.

    CONSTANTS:
        BEGIN OF travel_status,
            open TYPE c LENGTH 1 VALUE 'O' ,
            accepted TYPE c LENGTH 1 VALUE 'A' ,
            rejected TYPE c LENGTH 1 VALUE 'X' ,
        END OF travel_status.

    METHODS:
      GET_GLOBAL_AUTHORIZATIONS FOR GLOBAL AUTHORIZATION
        IMPORTING
           REQUEST requested_authorizations FOR Travel
        RESULT result,
      earlynumbering_create FOR NUMBERING
            IMPORTING entities FOR CREATE Travel,
      setStatusOpen FOR DETERMINE ON MODIFY
            IMPORTING keys FOR Travel~setStatusOpen,
      validateCustoemr FOR VALIDATE ON SAVE
            IMPORTING keys FOR Travel~validateCustoemr.

          METHODS validateDates FOR VALIDATE ON SAVE
            IMPORTING keys FOR Travel~validateDates.
          METHODS deductDiscount FOR MODIFY
            IMPORTING keys FOR ACTION Travel~deductDiscount RESULT result.
          METHODS copyTravel FOR MODIFY
            IMPORTING keys FOR ACTION Travel~copyTravel.
          METHODS acceptTravel FOR MODIFY
            IMPORTING keys FOR ACTION Travel~acceptTravel RESULT result.

          METHODS rejectTravel FOR MODIFY
            IMPORTING keys FOR ACTION Travel~rejectTravel RESULT result.
          METHODS get_instance_features FOR INSTANCE FEATURES
            IMPORTING keys REQUEST requested_features FOR Travel RESULT result.
ENDCLASS.

CLASS LHC_ZRAP100_R_TRAVELTP_14 IMPLEMENTATION.
  METHOD GET_GLOBAL_AUTHORIZATIONS.
  ENDMETHOD.
  METHOD earlynumbering_create.
  DATA:
      entity TYPE STRUCTURE FOR CREATE zrap100_r_traveltp_14,
      travel_id_max TYPE /dmo/travel_id,
      use_number_range TYPE abap_bool VALUE abap_true.

  LOOP AT entities INTO entity WHERE TravelID IS NOT INITIAL.
    APPEND CORRESPONDING #( entity )  TO mapped-travel.
  ENDLOOP.

  DATA(entities_wo_travelid) = entities.
  DELETE entities_wo_travelid WHERE TravelID IS NOT INITIAL.


  IF use_number_range = abap_true.

    TRY.
        cl_numberrange_runtime=>number_get(
            EXPORTING
                nr_range_nr = '01'
                object = '/DMO/TRV_M'
                quantity = CONV #( lines( entities_wo_travelid ) )
            IMPORTING
                number = DATA(number_range_key)
                returncode  = DATA(number_range_return_code)
                returned_quantity = DATA(number_Range_Returned_quantity)

         ).

    CATCH cx_number_ranges INTO DATA(lx_number_ranges).
        LOOP AT entities_wo_travelid INTO entity.
            APPEND VALUE #(
                    %cid = entity-%cid
                    %is_draft = entity-%is_draft
                    %key = entity-%key
                    %msg = lx_number_ranges
              ) TO reported-travel.
              APPEND VALUE #(
                %cid = entity-%cid
                %is_draft = entity-%is_draft
                %key = entity-%key

               ) TO failed-travel.
        ENDLOOP.
    ENDTRY.
    travel_id_max = number_range_key - number_range_returned_quantity.
    ELSE.
    SELECT SINGLE FROM zrap100_atrav14 FIELDS Max( travel_id ) INTO @travel_id_max.
    SELECT SINGLE FROM zrap100_dtrav14 FIELDS Max( travelid ) INTO @DATA(max_travelid_draft).
    IF max_travelid_draft > travel_id_max.
        travel_id_max = max_travelid_draft.
    ENDIF.
    ENDIF.
    LOOP AT entities_wo_travelid INTO entity.
        travel_id_max += 1.
        entity-TravelID = travel_id_max.
        APPEND VALUE #(
            %cid = entity-%cid
            %key = entity-%key
            %is_draft = entity-%is_draft
         ) TO mapped-travel.
    ENDLOOP.



  ENDMETHOD.

  METHOD setStatusOpen.
    READ ENTITIES OF zrap100_r_traveltp_14 IN LOCAL MODE
    ENTITY Travel
    ALL FIELDS
    WITH CORRESPONDING #( keys )
    RESULT DATA(lt_travel)
    FAILED DATA(read_failed).

*    LOOP AT lt_travel ASSIGNING FIELD-SYMBOL(<lr_travel>).
*        <lr_travel>-OverallStatus = travel_status-open.
*    ENDLOOP.

    MODIFY ENTITIES OF zrap100_r_traveltp_14 IN LOCAL MODE
    ENTITY Travel
    UPDATE FIELDS ( OverallStatus )
    WITH VALUE #(
        FOR lr_travel IN lt_travel
        (
            %tky = lr_travel-%tky
            overallstatus = travel_status-open
        )
    )
    REPORTED DATA(update_reported).
    reported = CORRESPONDING #( DEEP update_reported ).



  ENDMETHOD.

  METHOD validateCustoemr.
    READ ENTITIES OF zrap100_r_traveltp_14 IN LOCAL MODE
    ENTITY travel
    ALL FIELDS
    WITH CORRESPONDING #( keys )
    RESULT DATA(lt_selectedTravel).

*    DATA customers TYPE SORTED TABLE OF /dmo/customer WITH UNIQUE KEY customer_id .
*
*    customers = CORRESPONDING #( lt_selectedTravel DISCARDING DUPLICATES MAPPING customer_id = CustomerID EXCEPT * ).

    LOOP AT lt_selectedTravel INTO DATA(ls_entity).
        SELECT SINGLE *
        FROM /dmo/customer
        WHERE customer_id = @ls_entity-CustomerID
        INTO @DATA(ls_customer).

        IF sy-subrc NE 0.
        APPEND VALUE #( %key = ls_entity-%key ) TO failed-travel.
        APPEND VALUE #(
            %key = ls_entity-%key
            %element-CustomerID = if_abap_behv=>mk-on
            %msg = new_message_with_text(
                severity = if_abap_behv_message=>severity-error
                text = 'Customer does not exisr'
             )
        ) TO reported-travel.
        ENDIF.

    ENDLOOP.


  ENDMETHOD.

  METHOD validateDates.
    READ ENTITIES OF zrap100_r_traveltp_14 IN LOCAL MODE
    ENTITY travel
    ALL FIELDS
    WITH CORRESPONDING #( keys )
    RESULT DATA(travels).

    LOOP AT travels INTO DATA(travel).
        IF travel-BeginDate < cl_abap_context_info=>get_system_date( ).
            APPEND VALUE #( %key = travel-%key ) TO failed-travel.
            APPEND VALUE #(
                %key = travel-%key
                %element-BeginDate = if_abap_behv=>mk-on
                %msg = new_message_with_text(
                    severity = if_abap_behv_message=>severity-error
                    text = 'Begin date is not in the future'
                )
            ) TO reported-travel.
        ENDIF.
        IF travel-EndDate < travel-BeginDate.
            APPEND VALUE #( %key = travel-%key ) TO failed-travel.
            APPEND VALUE #(
                %key = travel-%key
                %element-EndDate = if_abap_behv=>mk-on
                %msg = new_message_with_text(
                    severity = if_abap_behv_message=>severity-error
                    text = 'EndDate is not after Begin Date'
                )

            ) TO reported-travel.
        ENDIF.

    ENDLOOP.
  ENDMETHOD.

  METHOD deductDiscount.

    DATA travels_for_update TYPE TABLE FOR UPDATE ZRAP100_R_TRAVELTP_14.

    DATA(valid_keys) = keys.

    LOOP AT valid_keys ASSIGNING FIELD-SYMBOL(<valid_key>)
    WHERE %param-discount_percent IS INITIAL OR %param-discount_percent > 100 OR %param-discount_percent <= 0.
        APPEND VALUE #( %key = <valid_key>-%key ) TO failed-travel.
        APPEND VALUE #(
            %key = <valid_key>-%key
            %element-TotalPrice = if_abap_behv=>mk-on
            %op-%action-deductDiscount = if_abap_behv=>mk-on
            %msg = new_message_with_text(
                severity = if_abap_behv_message=>severity-error
                text = 'invalid discount percent'

             )

         ) TO reported-travel.

        DELETE valid_keys INDEX sy-tabix.


    ENDLOOP.

    CHECK valid_keys IS NOT INITIAL.

    READ ENTITIES OF ZRAP100_R_TRAVELTP_14 IN LOCAL MODE
    ENTITY travel
    ALL FIELDS
    WITH CORRESPONDING #( valid_keys )
    RESULT DATA(selected_rows).


    LOOP AT selected_rows ASSIGNING FIELD-SYMBOL(<row>).
        IF <row>-BookingFee IS NOT INITIAL.
            DATA percentage TYPE decfloat16.
            DATA(discount_percent)  = valid_keys[ key draft %tky = <row>-%tky ]-%param-discount_percent.
            percentage = discount_percent / 100.
            <row>-BookingFee = <row>-BookingFee * ( 1 - percentage ).
            APPEND VALUE #(
                %tky = <row>-%tky
                BookingFee = <row>-BookingFee
             ) TO travels_for_update.
        ENDIF.
    ENDLOOP.

     MODIFY ENTITIES OF ZRAP100_R_TRAVELTP_14 IN LOCAL MODE
     ENTITY travel
     UPDATE FIELDS ( BookingFee )
     WITH travels_for_update.

     READ ENTITIES OF ZRAP100_R_TRAVELTP_14 IN LOCAL MODE
     ENTITY Travel
     ALL FIELDS WITH
     CORRESPONDING #( selected_rows )
     RESULT DATA(travels_with_discount).

     result = VALUE #( FOR travel IN travels_with_discount ( %tky = travel-%tky %param = travel ) ).

  ENDMETHOD.

  METHOD copyTravel.

    DATA:
        travels_to_create TYPE TABLE FOR CREATE ZRAP100_R_TRAVELTP_14.

    READ ENTITIES OF ZRAP100_R_TRAVELTP_14 IN LOCAL MODE
    ENTITY travel
    ALL FIELDS WITH
    CORRESPONDING #( keys )
    RESULT DATA(travels).

    LOOP AT travels ASSIGNING FIELD-SYMBOL(<travel>).
        APPEND VALUE #(
            %cid = keys[ KEY entity %key = <travel>-%key ]-%cid
            %is_draft = keys[ KEY entity %key = <travel>-%key ]-%param-%is_draft
            %data = CORRESPONDING #( <travel> EXCEPT TravelID )
        ) TO travels_to_create ASSIGNING FIELD-SYMBOL(<travel_to_create>).
        <travel_to_create>-BeginDate = cl_abap_context_info=>get_system_date(  ).
        <travel_to_create>-EndDate = cl_abap_context_info=>get_system_date( ) + 30.
        <travel_to_create>-OverallStatus = travel_status-open.
    ENDLOOP.

    MODIFY ENTITIES OF zrap100_r_traveltp_14 IN LOCAL MODE
    ENTITY travel
    CREATE FIELDS ( AgencyID CustomerID BeginDate EndDate BookingFee
                        TotalPrice CurrencyCode OverallStatus Description )
    WITH travels_to_create
    MAPPED DATA(mapped_create).

    mapped-travel = mapped_create-travel.

  ENDMETHOD.

  METHOD acceptTravel.


    MODIFY ENTITIES of zrap100_r_traveltp_14 IN LOCAL MODE
    ENTITY travel
    UPDATE FIELDS ( OverallStatus )
    WITH VALUE #(
        FOR key IN keys (
            %tky = key-%tky
            OverallStatus = travel_status-accepted
        )
     ).

     READ ENTITIES OF zrap100_r_traveltp_14 IN LOCAL MODE
     ENTITY travel
     ALL FIELDS WITH
     CORRESPONDING #( keys )
     RESULT DATA(travels).

     result = VALUE #(
        FOR travel in travels (
            %tky = travel-%tky
            %param = travel
        )
     ).

  ENDMETHOD.

  METHOD rejectTravel.
        MODIFY ENTITIES of zrap100_r_traveltp_14 IN LOCAL MODE
    ENTITY travel
    UPDATE FIELDS ( OverallStatus )
    WITH VALUE #(
        FOR key IN keys (
            %tky = key-%tky
            OverallStatus = travel_status-rejected
        )
     ).

     READ ENTITIES OF zrap100_r_traveltp_14 IN LOCAL MODE
     ENTITY travel
     ALL FIELDS WITH
     CORRESPONDING #( keys )
     RESULT DATA(travels).

     result = VALUE #(
        FOR travel in travels (
            %tky = travel-%tky
            %param = travel
        )
     ).
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF ZRAP100_R_TRAVELTP_14 IN LOCAL MODE
    ENTITY travel
    ALL FIELDS WITH
    CORRESPONDING #( keys )
    RESULT DATA(travels).

    result = VALUE #(
    FOR travel IN travels (
        %tky = travel-%tky
        %features-%update = COND #( WHEN travel-OverallStatus = travel_status-accepted
                                    THEN if_abap_behv=>fc-o-disabled ELSE if_abap_behv=>fc-o-enabled )
        %features-%delete = COND #( WHEN travel-OverallStatus = travel_status-open
                                    THEN if_abap_behv=>fc-o-disabled ELSE if_abap_behv=>fc-o-enabled )
       %action-Edit           = COND #( WHEN travel-OverallStatus = travel_status-accepted
                                        THEN if_abap_behv=>fc-o-disabled ELSE if_abap_behv=>fc-o-enabled   )
       %action-acceptTravel   = COND #( WHEN travel-OverallStatus = travel_status-accepted
                                        THEN if_abap_behv=>fc-o-disabled ELSE if_abap_behv=>fc-o-enabled   )
       %action-rejectTravel   = COND #( WHEN travel-OverallStatus = travel_status-rejected
                                        THEN if_abap_behv=>fc-o-disabled ELSE if_abap_behv=>fc-o-enabled   )
       %action-deductDiscount = COND #( WHEN travel-OverallStatus = travel_status-open
                                        THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled   )
    )
     ).


  ENDMETHOD.

ENDCLASS.
