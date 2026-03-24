-module(trcr_user).
-include("records.hrl").
-export([start/2, send_msg/2, leave/1, crash/1]).

start(ServerPid, Name) ->
    spawn(?MODULE, init, [ServerPid, Name]).
init(ServerPid, Name) ->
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
            io:format("User ~s gets -> User ~s: ~s~n", [Name, From, Message]),
            user_loop(ServerPid, Name);
        {user_joined, NameJoined} ->
            io:format("Server tells User ~s: User ~s joined the room.~n", [Name, NameJoined]),
            user_loop(ServerPid, Name);
        {user_left, NameLeft} ->
            io:format("Server tells User ~s: User ~s has disconnected.~n", [Name, NameLeft]),
            user_loop(ServerPid, Name);
        {error, name_taken} ->
            io:format("Username ~s is already taken!~n",[Name]),
            ok;
        leave ->
            ServerPid ! {leave, self()},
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