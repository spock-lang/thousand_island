defmodule ThousandIsland.ShutdownListenerRegressionTest do
  use ExUnit.Case, async: true

  defmodule NoopHandler do
    use ThousandIsland.Handler
  end

  test "ShutdownListener.terminate/2 exits cleanly when Listener has already stopped" do
    server = start_supervised!({ThousandIsland, port: 0, num_acceptors: 1, handler_module: NoopHandler})

    listener_pid = ThousandIsland.Server.listener_pid(server)
    shutdown_pid =
      server
      |> Supervisor.which_children()
      |> Enum.find_value(fn {:shutdown_listener, pid, _, _} -> pid; _ -> nil end)

    _ = :sys.get_state(shutdown_pid)
    :ok = ThousandIsland.Listener.stop(listener_pid)

    ref = Process.monitor(shutdown_pid)
    assert :ok = Supervisor.terminate_child(server, :shutdown_listener)
    assert_receive {:DOWN, ^ref, :process, ^shutdown_pid, :shutdown}, 1_000
  end
end
