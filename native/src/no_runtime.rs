//! The Node-API functions, for the unit tests: they run on the computer that builds, where no
//! runtime has them, and call none.

macro_rules! absent {
    ($($name:ident)*) => {$(
        #[unsafe(no_mangle)]
        extern "C" fn $name() -> i32 {
            // The module registers itself as it loads; anything else is a test gone wrong.
            assert_eq!(stringify!($name), "napi_module_register");
            0
        }
    )*};
}

absent! {
    napi_add_env_cleanup_hook
    napi_call_function
    napi_call_threadsafe_function
    napi_create_error
    napi_create_function
    napi_create_object
    napi_create_reference
    napi_create_string_utf8
    napi_create_threadsafe_function
    napi_define_class
    napi_delete_reference
    napi_get_and_clear_last_exception
    napi_get_global
    napi_get_named_property
    napi_get_prototype
    napi_get_reference_value
    napi_is_error
    napi_is_exception_pending
    napi_module_register
    napi_reference_unref
    napi_set_named_property
    napi_strict_equals
    napi_throw
    napi_throw_error
    napi_typeof
    napi_unref_threadsafe_function
}
