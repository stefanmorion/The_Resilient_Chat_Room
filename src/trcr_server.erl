-module(trcr_server).
-include("records.hrl").
-export([start/0, broadcast/2, find_name_by_pid/2, name_exists/2]).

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
                    broadcast({join, Name}, Users),
                    loop([NewUser | Users])
            end;
        {message, Message, Name} ->
            broadcast({message, Name, Message}, Users),
            loop(Users);
        {'EXIT', UserPid, _Reason} ->
            case find_name_by_pid(UserPid, Users) of
                undefined ->
                    loop(Users);
                Name ->
                    NewUsers = lists:filter(
                        fun(User) -> User#user.pid =/= UserPid end,
                        Users
                    ),    
                    broadcast({leave, Name}, NewUsers),
                    loop(NewUsers)
            end;
        {leave, UserPid} ->
            case find_name_by_pid(UserPid, Users) of
                undefined ->
                    loop(Users);
                Name ->
                    NewUsers = lists:filter(
                        fun(User) -> User#user.pid =/= UserPid end,
                        Users
                    ),    
                    broadcast({leave, Name}, NewUsers),
                    loop(NewUsers)
            end
    end.
broadcast({join, Name}, Users) ->
    lists:foreach(
        fun(User) -> User#user.pid ! {user_joined, Name} end,
        lists:filter(fun(User) -> User#user.name =/= Name end, Users)
        );
broadcast({leave, Name}, Users) ->
    lists:foreach(fun(User) -> User#user.pid ! {user_left, Name} end, Users);
broadcast({message, Name, Message}, Users) ->
    lists:foreach(
        fun(User) -> User#user.pid ! {message, Name, Message} end,
        lists:filter(fun(User) -> User#user.name =/= Name end, Users)
        ).
find_name_by_pid(Pid, Users) ->
    case lists:filter(fun(User) -> User#user.pid =:= Pid end, Users) of
        [User] -> User#user.name;
        [] -> undefined
    end.
name_exists(Name, Users) ->
    lists:any(fun(U) -> U#user.name =:= Name end, Users).