module FlootyAbstract

include("abstract.jl")

export AbstractLLMProvider, AbstractProviderObject, AbstractAttachment, AbstractMessage
export AbstractEmbedder, AbstractContextStore
export AbstractTool, AbstractToolCall

# Web search abstractions
export AbstractSearchResult, AbstractSearchResponse, AbstractFetchResponse, AbstractWebSearchProvider
export result_title, result_url, result_content, search_results
export fetch_title, fetch_content, fetch_links

# Speech abstractions
export AbstractSpeechResponse, AbstractSpeechProvider
export speech, speech_audio, speech_format, speech_mime, speech_model
export speech_voices, supports_speech
export web_search, web_fetch, web_search_tool, web_fetch_tool, default_web_search_provider
export AbstractModel, model_name, model_provider
export list_provider_models
export OpenAICompatibleProvider, AnthropicCompatibleProvider
export AbstractAgent, role, provider, context, tools, chat, create_agent, list_default_tools, get_messages
export ToolResult
export AbstractFlootyError, ToolError, error_message
export role, content, tool_calls, tool_call_id, tool_name, images, attachment_path, attachment_type, attachment_mime
export call_id, call_name, call_arguments
export tool_description, tool_parameters, tool_signature
export execute_tool, register_tool_handler!, get_tool_handler
export register_tool_provider!, unregister_tool_provider!, 
       get_all_tools, clear_tool_providers!
export create_message, create_provider_instance, create_embedder, create_image_data, create_attachments, chat, chat_stream
export create_stream
export set_inference_api_url
export add_message!, clear_history!
export AbstractSession, AbstractSessionLayer, AbstractSessionManager, SessionStatus, SESSION_ACTIVE, SESSION_PAUSED, SESSION_CLOSED
export SessionLayerDescriptor, SessionChatHooks, SessionCommand, SessionLayerMeta
export register_session_layer!, session_layer, session_layers, session_layer_for_session!
export session_capabilities, session_asset_prefix, session_command!, session_close!, session_attach!, session_open!
export register_session_layer_meta!, session_layer_meta, session_role, session_context_kind, session_providers
export session_chat_turn!, session_start_chat!, session_stop_chat!
export session_id, session_name, session_status, session_agents, session_workspace, session_context
export session_created_at, session_updated_at, session_tools
export create_session, create_session!, pause_session, resume_session, close_session, close_session!
export add_agent_to_session!, remove_agent_from_session!, get_agent_from_session
export create_subagent_in_session!
export get_session, get_active_session, set_active_session!, list_sessions, close_all_sessions!
export AbstractPersistenceBackend, AbstractPersistable, save!, load, delete!, list, persistable_id
export AbstractWorkspace, workspace_id, workspace_folders, workspace_permissions
export add_folder_to_workspace!, remove_folder_from_workspace!, get_folder_from_workspace
export AbstractPermission, permission_resource, permission_actions, check_permission
export AbstractResource, resource_type
export AbstractIdentity, identity_id, identity_type, identity_name
export PermissionGrant, PermissionSet, PermissionCheckResult
export grant_permission!, revoke_permission!
export AbstractExecutionContext, context_session, context_workspace, context_tools, context_permissions, validate_context
export AbstractWorkflow
export AbstractApplication, application_name, application_type, initialize_application!, shutdown_application!
export get_execution_context, handle_application_command, emit_event
export AbstractNamedPort, namedport_name, namedport_url, namedport_port, namedport_pid, namedport_active
export AbstractNamedPortManager, portmanager_register!, portmanager_unregister!, portmanager_get, portmanager_list, portmanager_resolve
export AbstractCore, AbstractFrontend, AbstractCoreManager
export CoreStatus, CORE_IDLE, CORE_RUNNING, CORE_STOPPING, CORE_STOPPED, CORE_ERROR
export FrontendStatus, FRONTEND_CONNECTING, FRONTEND_CONNECTED, FRONTEND_DISCONNECTING, FRONTEND_DISCONNECTED, FRONTEND_ERROR
export core_id, core_name, core_status, core_session_manager, core_port
export start_core!, stop_core!, run_loop, core_handle_command
export core_get_execution_context, core_emit_event
export frontend_connected!, frontend_disconnected!, list_frontends
export frontend_id, frontend_type, frontend_core_id, frontend_status
export frontend_connect!, frontend_disconnect!
export frontend_send, frontend_receive, frontend_handle_message
export manager_start_core!, manager_stop_core!
export manager_get_core, manager_list_cores, manager_running_cores
export AbstractTransport, AbstractConnection
export AbstractWebBridge, web_bind!, web_bind_raw!, web_eval!
export AbstractSessionUI, ui_active_session_id, ui_set_active_session!, ui_resolve_session_id
export ui_apply_ownership!, ui_push_assist!, ui_push_pending_assist!, ui_push_feedback!
export start_listening, stop_transport
export transport_send, transport_broadcast, transport_connections
export connection_id, connection_is_connected, connection_remote_addr

# Protocol abstractions only (no concrete messages)
export AbstractProtocol, AbstractProtocolMessage
export AbstractClientRequest, AbstractServerMessage
export AbstractProtocolSerializer, serialize, deserialize
export AbstractProtocolHandler, AbstractClientProtocol, AbstractServerProtocol
export AbstractProtocolConnection
export AbstractMessageFactory, create_message
export ProtocolTrait, BinaryProtocol, TextProtocol, protocol_trait
export message_type
export handle_client_request, handle_server_message
export send_message, receive_message

# Observable Protocol exports
export logged_handle_request

end # module FlootyAbstract
