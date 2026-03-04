CLASS zrap100_tc_travel_eml_14 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT
  .

  PUBLIC SECTION.
  PROTECTED SECTION.
  PRIVATE SECTION.
      CLASS-DATA:
      cds_test_environment TYPE REF TO if_cds_test_environment,
      sql_test_environment TYPE REF TO if_osql_test_environment,
      begin_date           TYPE /dmo/begin_date,
      end_date             TYPE /dmo/end_date,
      agency_mock_data     TYPE STANDARD TABLE OF /dmo/agency,
      customer_mock_data   TYPE STANDARD TABLE OF /dmo/customer.

    CLASS-METHODS:
      class_setup,    " setup test double framework
      class_teardown. " stop test doubles
   METHODS:
      setup,          " reset test doubles
      teardown.       " rollback any changes

   METHODS:
      " CUT: create with action call and commit
      create_with_action FOR TESTING RAISING cx_static_check.
ENDCLASS.



CLASS zrap100_tc_travel_eml_14 IMPLEMENTATION.
  METHOD class_setup.
   " create the test doubles for the underlying CDS entities
   cds_test_environment = cl_cds_test_environment=>create_for_multiple_cds(
                     i_for_entities = VALUE #(
                       ( i_for_entity = 'ZRAP100_R_TravelTP_###' ) ) ).

   " create test doubles for additional used tables.
   sql_test_environment = cl_osql_test_environment=>create(
   i_dependency_list = VALUE #( ( '/DMO/AGENCY' )
                                ( '/DMO/CUSTOMER' ) ) ).

   " prepare the test data
   begin_date = cl_abap_context_info=>get_system_date( ) + 10.
   end_date   = cl_abap_context_info=>get_system_date( ) + 30.

   agency_mock_data   = VALUE #( ( agency_id = '070041' name = 'Agency 070041' ) ).
   customer_mock_data = VALUE #( ( customer_id = '000093' last_name = 'Customer 000093' ) ).
  ENDMETHOD.

  METHOD class_teardown.

  ENDMETHOD.

  METHOD create_with_action.

  ENDMETHOD.

  METHOD setup.

  ENDMETHOD.

  METHOD teardown.

  ENDMETHOD.

ENDCLASS.
