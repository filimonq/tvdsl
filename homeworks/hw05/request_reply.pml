mtype = { IDLE, WAITING, REPLIED };
mtype phase = IDLE;
byte request_id = 0;
byte reply_id = 0;
// сохраняем, был ли запрос в работе до последнего приёма или ответа
bool was_pending = false;

#ifdef ALLOW_STALL
// отмечаем шаг ожидания, чтобы он был виден в трассе
bit tick = 0;
#endif

inline accept_request(id) {
    was_pending = (request_id != 0);
    request_id = id;
    phase = WAITING
}

active proctype Protocol() {
    do
    :: d_step { phase == IDLE -> accept_request(1) }
    :: d_step { phase == IDLE -> accept_request(2) }
    :: d_step {
        phase == WAITING ->
        was_pending = (request_id != 0);
        reply_id = request_id;
        phase = REPLIED
    }
#ifdef ALLOW_STALL
    :: d_step { phase == WAITING -> tick = 1 - tick }
#endif
    :: d_step {
        phase == REPLIED ->
        request_id = 0;
        reply_id = 0;
        was_pending = false;
        phase = IDLE
    }
    od
}

ltl no_unsolicited_reply { [] (phase == REPLIED -> was_pending) }
ltl reply_matches_request { [] (phase == REPLIED -> reply_id == request_id) }
ltl no_overlapping_requests { [] (phase == WAITING -> !was_pending) }
ltl eventual_reply { [] (phase == WAITING -> <> (phase == REPLIED)) }
