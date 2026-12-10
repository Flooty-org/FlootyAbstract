abstract type AbstractSessionUI end

ui_active_session_id(ui::AbstractSessionUI) = ""
ui_set_active_session!(ui::AbstractSessionUI, session_id::AbstractString) = nothing
ui_resolve_session_id(ui::AbstractSessionUI, session_id::AbstractString) = String(session_id)
ui_apply_ownership!(ui::AbstractSessionUI, action::Symbol, session_id::AbstractString) = false
ui_push_assist!(ui::AbstractSessionUI, session_id::AbstractString, text::AbstractString) = false
ui_push_pending_assist!(ui::AbstractSessionUI, tab::AbstractString, text::AbstractString) = false
ui_push_feedback!(ui::AbstractSessionUI, title::AbstractString, text::AbstractString, kind::AbstractString; session_id::AbstractString = "") = nothing