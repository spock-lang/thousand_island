defmodule ThousandIsland.InfoConcurrentSuspendDstTest do
  use ExUnit.Case, async: true

  defmodule NoopHandler do
    use ThousandIsland.Handler
  end

  test "ThousandIsland.info/1 never crashes or returns inconsistent status/local_info during concurrent suspend/resume" do
    server = start_supervised!({ThousandIsland, port: 0, num_acceptors: 2, handler_module: NoopHandler})
    parent = self()
    toggler = spawn(fn ->
      for _ <- 1..25 do
        _ = ThousandIsland.suspend(server)
        _ = ThousandIsland.resume(server)
      end
      send(parent, :done)
    end)

    Stream.repeatedly(fn -> ThousandIsland.info(server) end)
    |> Enum.take_while(fn res ->
      case res do
        {:ok, %{status: :suspended, local_info: info}} -> assert is_nil(info)
        {:ok, %{status: :running, local_info: info}} -> refute is_nil(info)
        :error -> :ok
      end
      Process.alive?(toggler)
    end)

    assert_receive :done, 5_000
  end
end
