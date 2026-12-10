abstract type AbstractSessionLayer <: AbstractSession end

const SESSION_LAYER_DOMAINS = (:terminal, :chat, :document, :browser, :binary, :custom)
const SESSION_LAYER_CAPABILITIES = Set((:chat, :attach, :resize, :command, :close, :url, :monitor, :persistence, :parent_link, :split))

struct SessionChatHooks
    turn::Any
    monitor::Any
    stop::Any
    prompt::Any
end

struct SessionLayerDescriptor
    kind::Symbol
    title::String
    domain::Symbol
    capabilities::Vector{Symbol}
    match::Any
    open::Any
    attach::Any
    command::Any
    close::Any
    asset_prefix::String
    url::Union{Nothing,Any}
    chat::Union{Nothing,SessionChatHooks}
end

struct SessionCommand
    kind::Symbol
    command::Symbol
    session_id::String
    payload::Dict{String,Any}
end

const SESSION_LAYERS = Dict{Symbol,SessionLayerDescriptor}()
const SESSION_LAYERS_LOCK = ReentrantLock()

_callable(value) = value isa Function
_layer_kind(kind) = Symbol(lowercase(strip(String(kind))))

function validate_session_layer(descriptor::SessionLayerDescriptor)
    isempty(descriptor.title) && throw(ArgumentError("session layer title must not be empty"))
    descriptor.kind == _layer_kind(descriptor.kind) ||
        throw(ArgumentError("session layer kind must be lowercase: $(descriptor.kind)"))
    descriptor.domain in SESSION_LAYER_DOMAINS ||
        throw(ArgumentError("unsupported session layer domain: $(descriptor.domain)"))
    isempty(descriptor.asset_prefix) &&
        throw(ArgumentError("session layer `$(descriptor.kind)` must provide an asset prefix"))
    all(capability -> capability in SESSION_LAYER_CAPABILITIES, descriptor.capabilities) ||
        throw(ArgumentError("session layer `$(descriptor.kind)` has unknown capabilities"))
    :attach in descriptor.capabilities && :command in descriptor.capabilities &&
        :close in descriptor.capabilities ||
        throw(ArgumentError("session layer `$(descriptor.kind)` must implement attach, command and close"))
    for field in (:match, :open, :attach, :command, :close)
        _callable(getfield(descriptor, field)) ||
            throw(ArgumentError("session layer `$(descriptor.kind)` `$field` must be callable"))
    end
    if descriptor.chat !== nothing
        :chat in descriptor.capabilities ||
            throw(ArgumentError("session layer `$(descriptor.kind)` declares chat hooks without the :chat capability"))
        for field in (:turn, :monitor, :stop)
            _callable(getfield(descriptor.chat, field)) ||
                throw(ArgumentError("session layer `$(descriptor.kind)` chat `$field` must be callable"))
        end
        descriptor.chat.prompt === nothing || _callable(descriptor.chat.prompt) ||
            throw(ArgumentError("session layer `$(descriptor.kind)` chat prompt must be callable or nothing"))
    end
    descriptor.url === nothing || _callable(descriptor.url) ||
        throw(ArgumentError("session layer `$(descriptor.kind)` url must be callable or nothing"))
    descriptor
end

function register_session_layer!(descriptor::SessionLayerDescriptor)
    validate_session_layer(descriptor)
    lock(SESSION_LAYERS_LOCK) do
        SESSION_LAYERS[descriptor.kind] = descriptor
    end
    descriptor
end

register_session_layer!(layer::AbstractSessionLayer, descriptor::SessionLayerDescriptor) =
    register_session_layer!(descriptor)

session_layer(kind) =
    lock(SESSION_LAYERS_LOCK) do
        get(SESSION_LAYERS, _layer_kind(kind), nothing)
    end

require_session_layer(kind) = begin
    descriptor = session_layer(kind)
    descriptor === nothing && throw(ArgumentError("unknown session layer: $kind"))
    descriptor
end

session_layers() =
    [require_session_layer(kind) for kind in lock(SESSION_LAYERS_LOCK) do
        collect(keys(SESSION_LAYERS))
    end]

function session_layer_for_session!(sess)
    descriptors = lock(SESSION_LAYERS_LOCK) do
        collect(values(SESSION_LAYERS))
    end
    for descriptor in descriptors
        try
            descriptor.match(sess) && return descriptor
        catch err
            @debug "session layer matcher failed" layer = descriptor.kind exception = (err, catch_backtrace())
        end
    end
    nothing
end

session_asset_prefix(kind) =
    require_session_layer(kind).asset_prefix

session_capabilities(kind) =
    copy(require_session_layer(kind).capabilities)

function session_url(sess)
    descriptor = session_layer_for_session!(sess)
    descriptor === nothing && return ""
    descriptor.url === nothing && return ""
    try
        String(descriptor.url(sess))
    catch err
        @debug "session layer url failed" exception = (err, catch_backtrace())
        ""
    end
end

function session_chat_turn!(sess, wv, text::AbstractString, tab = "", selection = "")
    descriptor = session_layer_for_session!(sess)
    descriptor === nothing && throw(ArgumentError("no session layer for $(typeof(sess))"))
    descriptor.chat === nothing && throw(ArgumentError("session layer `$(descriptor.kind)` has no chat contract"))
    descriptor.chat.turn(sess, wv, text, tab, selection)
end

function session_start_chat!(sess, wv = nothing)
    descriptor = session_layer_for_session!(sess)
    descriptor === nothing && return false
    descriptor.chat === nothing && return false
    try
        descriptor.chat.monitor(sess, wv)
        true
    catch err
        @debug "session chat monitor failed" exception = (err, catch_backtrace())
        false
    end
end

function session_stop_chat!(sess)
    descriptor = session_layer_for_session!(sess)
    descriptor === nothing && return false
    descriptor.chat === nothing && return false
    try
        descriptor.chat.stop(sess)
        true
    catch err
        @debug "session chat stop failed" exception = (err, catch_backtrace())
        false
    end
end

function session_command!(sess, command::Symbol; payload = Dict{String,Any}())
    command = _layer_kind(command)
    descriptor = session_layer_for_session!(sess)
    descriptor === nothing && return false
    localPayload = Dict{String,Any}(String(k) => v for (k, v) in payload)
    descriptor.command(sess, command, localPayload)
end

function session_close!(sess)
    descriptor = session_layer_for_session!(sess)
    descriptor === nothing && return false
    session_stop_chat!(sess)
    descriptor.close(sess)
end

function session_attach!(sess, target)
    descriptor = session_layer_for_session!(sess)
    descriptor === nothing && return false
    descriptor.attach(sess, target)
end

function session_open!(kind; kwargs...)
    descriptor = require_session_layer(kind)
    descriptor.open(; kwargs...)
end

# ---- layer metadata: role, context kind, providers ---------------------------
#
# The descriptor is the type-level contract (open/attach/command/close). This
# side table carries the *session role* and the *context/provider* choices that
# the graph, timeline and workspace layers need, without changing every existing
# descriptor constructor.

const SESSION_LAYER_ROLES = Set((:main, :utility, :root))
const SESSION_CONTEXT_KINDS = Set((:conversation, :timeline))
const SESSION_LAYER_PROVIDERS = Set((:local, :ssh))

struct SessionLayerMeta
    role::Symbol
    context_kind::Symbol
    providers::Vector{Symbol}
end

SessionLayerMeta(; role::Symbol = :utility,
                 context_kind::Symbol = :conversation,
                 providers = Symbol[]) =
    SessionLayerMeta(role, context_kind, Symbol[Symbol(p) for p in providers])

const SESSION_LAYER_META = Dict{Symbol,SessionLayerMeta}()
const SESSION_LAYER_META_LOCK = ReentrantLock()

function validate_session_layer_meta(kind::Symbol, meta::SessionLayerMeta)
    kind == _layer_kind(kind) ||
        throw(ArgumentError("session layer meta kind must be lowercase: $kind"))
    meta.role in SESSION_LAYER_ROLES ||
        throw(ArgumentError("unknown session role: $(meta.role)"))
    meta.context_kind in SESSION_CONTEXT_KINDS ||
        throw(ArgumentError("unknown context kind: $(meta.context_kind)"))
    all(p -> p in SESSION_LAYER_PROVIDERS, meta.providers) ||
        throw(ArgumentError("unknown session layer provider in $(meta.providers)"))
    return meta
end

function register_session_layer_meta!(kind::Symbol; role::Symbol = :utility,
                                      context_kind::Symbol = :conversation,
                                      providers = Symbol[])
    meta = validate_session_layer_meta(_layer_kind(kind),
        SessionLayerMeta(; role = role, context_kind = context_kind, providers = providers))
    lock(SESSION_LAYER_META_LOCK) do
        SESSION_LAYER_META[_layer_kind(kind)] = meta
    end
    return meta
end

session_layer_meta(kind) =
    lock(SESSION_LAYER_META_LOCK) do
        get(SESSION_LAYER_META, _layer_kind(kind), nothing)
    end

session_role(kind) = begin
    meta = session_layer_meta(kind)
    meta === nothing ? :utility : meta.role
end

session_context_kind(kind) = begin
    meta = session_layer_meta(kind)
    meta === nothing ? :conversation : meta.context_kind
end

session_providers(kind) = begin
    meta = session_layer_meta(kind)
    meta === nothing ? Symbol[] : copy(meta.providers)
end
