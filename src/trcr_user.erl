-module(trcr_user).
-include("records.hrl").
-compile(export_all).

start(ServerPid, Name) ->
    spawn(?MODULE, init, [ServerPid, Name]).
init(ServerPid, Name) ->
    process_flag(trap_exit, true),
    ServerPid ! {join, Name, self()},
    user_loop(ServerPid, Name).
send_msg(UserPid, Message) ->
    UserPid ! {send_msg, Message}.
leave(UserPid) ->
    UserPid ! leave.
crash(UserPid) ->
    UserPid ! crash.
user_loop(ServerPid, Name) ->
    receive
        {send_msg, Message} ->
            ServerPid ! {message, Message, Name},
            user_loop(ServerPid, Name);
        {message, From, Message} ->
            io:format("User ~s: ~s~n", [From, Message]),
            user_loop(ServerPid, Name);
        {user_joined, NameJoined} ->
            io:format("~s joined the chat.~n", [NameJoined]),
            user_loop(ServerPid, Name);
        {user_left, NameLeft} ->
            io:format("~s left the chat.~n", [NameLeft]),
            user_loop(ServerPid, Name);
        {error, name_taken} ->
            io:format("Username: ~s is already taken!~n",[Name]),
            ok;
        leave ->
            ServerPid ! {leave, Name},
            io:format("You have left the chat.~n"),
            ok;
        crash ->
            exit(simulated_crash);
        {'EXIT', ServerPid, Reason} ->
            io:format("Server died: ~p~n", [Reason]),
            ok;
        _ ->
            user_loop(ServerPid, Name)
    end.