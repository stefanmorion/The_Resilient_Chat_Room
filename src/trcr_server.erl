-module(trcr_server).
-include("records.hrl").
-compile(export_all).

start() ->
    spawn(?MODULE, init, []).
init() ->
    process_flag(trap_exit, true),
    io:format("Server starts and waits for messages.~n"),
    loop([]).
loop(Users) ->
    receive
        {join, Name, Pid} ->
            case name_exists(Name, Users) of
                true ->
                    Pid ! {error, name_taken},
                    loop(Users);
                false ->
                    erlang:link(Pid),
                    NewUser = #user{name=Name, pid=Pid},
                    Pid ! {msg, self(), "Connected."},
                    broadcast({join, Name}, Users),
                    loop([NewUser | Users])
            end;
        {message, Message, Name} ->
            broadcast({message, Name, Message}, Users),
            loop(Users);
        {'EXIT', _UserPid, _Reason} ->
            io:format("Something went wrong.~n");
        {leave, Name} ->
            io:format("User ~s left the chat.~n", [Name])
    end,
    loop(Users).
broadcast({join, Name}, Users) ->
    lists:foreach(
        fun(User) -> User#user.pid ! {user_joined, Name} end,
        lists:filter(fun(User) -> User#user.name =/= Name end, Users)
        );
broadcast({message, Name, Message}, Users) ->
    lists:foreach(
        fun(User) -> User#user.pid ! {message, Name, Message} end,
        lists:filter(fun(User) -> User#user.name =/= Name end, Users)
        ).
name_exists(Name, Users) ->
    lists:any(fun(U) -> U#user.name =:= Name end, Users).