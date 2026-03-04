CLASS zcl_data_14 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_oo_adt_classrun .
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_DATA_14 IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
  DATA:
      group_id TYPE string value '###',
      attachment TYPE /dmo/attachment,
      file_name TYPE /dmo/filename,
      mime_type TYPE /dmo/mime_type.

  DATA lt_travel TYPE STANDARD TABLE OF /dmo/travel.
  SELECT * FROM /dmo/travel INTO TABLE @lt_travel.
  DATA lt_travel_target TYPE STANDARD TABLE OF zrap100_atrav14.
  lt_travel_target = VALUE #(
  FOR s IN lt_travel
  (
    travel_id   = s-travel_id
    agency_id   = s-agency_id
    customer_id = s-customer_id
    begin_date  = s-begin_date
    end_date    = s-end_date
    booking_fee = s-booking_fee
    total_price = s-total_price
    currency_code = s-currency_code
    description = s-description
    overall_status = COND #(
    WHEN s-status = 'N' THEN 'O'
    WHEN s-status = 'P' THEN 'O'
    WHEN s-status = 'B' THEN 'A'
    ELSE 'X'
     )

    "optional: force allowed mimetypes if you want
    attachment = attachment
    mime_type  = mime_type
    file_name  = file_name

    created_by = s-createdby
    created_at = s-createdat
    local_last_changed_by = s-lastchangedby
    local_last_changed_at = s-lastchangedat
    last_changed_at = s-lastchangedat
  )
   ).
   INSERT zrap100_atrav14 FROM TABLE @lt_travel_target.
  ENDMETHOD.
ENDCLASS.
