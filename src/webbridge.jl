abstract type AbstractWebBridge end

web_bind!(bridge::AbstractWebBridge, name::AbstractString, handler::Function) =
    error("web_bind! not implemented for $(typeof(bridge))")

"Register a raw binding: `handler(seq, args)` owns when/how it answers the JS promise."
web_bind_raw!(bridge::AbstractWebBridge, name::AbstractString, handler::Function) =
    error("web_bind_raw! not implemented for $(typeof(bridge))")

web_eval!(bridge::AbstractWebBridge, script::AbstractString) =
    error("web_eval! not implemented for $(typeof(bridge))")

web_eval!(bridge::AbstractWebBridge, f::Function) =
    error("web_eval! not implemented for $(typeof(bridge))")