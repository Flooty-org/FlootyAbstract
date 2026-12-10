using Test
using FlootyAbstract

mutable struct DummyLayerSession <: AbstractSessionLayer
    id::String
    status::String
    parent::Union{Nothing,String}
    children::Vector{String}
end

DummyLayerSession(id::AbstractString) =
    DummyLayerSession(String(id), "ready", nothing, String[])

dummy_match(sess) = sess isa DummyLayerSession

dummy_open(; kwargs...) = DummyLayerSession("opened-session")

dummy_attach(sess, target) = target

dummy_command(sess::DummyLayerSession, command, payload) =
    command == :ping ? copy(payload) : false

dummy_close(sess::DummyLayerSession) = begin
    sess.status = "closed"
    true
end

dummy_chat_turn(sess::DummyLayerSession, wv, text, tab, selection) =
    (wv, text, tab, selection)

dummy_monitor(sess::DummyLayerSession, wv = nothing) = wv

dummy_stop(sess::DummyLayerSession) = begin
    sess.status = "stopped"
    true
end

validator_test_layer(kind, capabilities, asset_prefix = "/dummy/", chat = nothing) =
    FlootyAbstract.SessionLayerDescriptor(
        kind,
        String(kind),
        :custom,
        capabilities,
        dummy_match,
        dummy_open,
        dummy_attach,
        dummy_command,
        dummy_close,
        asset_prefix,
        nothing,
        chat,
    )

flooty_abstract_chat = FlootyAbstract.SessionChatHooks(
    dummy_chat_turn,
    dummy_monitor,
    dummy_stop,
    nothing,
)

dummy_descriptor = validator_test_layer(:dummy_test, [:attach, :command, :close, :chat], "/dummy/", flooty_abstract_chat)

@testset "session layer registry" begin
    FlootyAbstract.register_session_layer!(dummy_descriptor)
    registered = FlootyAbstract.session_layer(:dummy_test)
    @test registered === dummy_descriptor
    @test :chat in registered.capabilities
    @test registered.command !== nothing

    session = DummyLayerSession("dummy-test-session")
    @test FlootyAbstract.session_layer_for_session!(session) === dummy_descriptor
    payload = FlootyAbstract.session_command!(session, :ping; payload=Dict("page" => 7, "query" => "text"))
    @test payload["page"] == 7
    @test payload["query"] == "text"
    @test FlootyAbstract.session_chat_turn!(session, nothing, "hello", "tab", "sel") ==
        (nothing, "hello", "tab", "sel")
    @test FlootyAbstract.session_start_chat!(session)
    @test FlootyAbstract.session_stop_chat!(session)
    @test session.status == "stopped"
    @test FlootyAbstract.session_close!(session)
    @test session.status == "closed"
end

@testset "session layer validation" begin
    @test_throws ArgumentError FlootyAbstract.validate_session_layer(
        validator_test_layer(:missing_close, [:attach, :command]),
    )
    @test_throws ArgumentError FlootyAbstract.validate_session_layer(
        validator_test_layer(:missing_asset, [:attach, :command, :close], "") ,
    )

    invalidHook = FlootyAbstract.SessionChatHooks(nothing, dummy_monitor, dummy_stop, nothing)
    @test_throws ArgumentError FlootyAbstract.validate_session_layer(
        validator_test_layer(:bad_chat, [:attach, :command, :close, :chat], "/dummy/", invalidHook),
    )
end
