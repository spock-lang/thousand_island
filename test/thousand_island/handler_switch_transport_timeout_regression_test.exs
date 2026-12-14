defmodule ThousandIsland.HandlerSwitchTransportTimeoutRegressionTest do
  use ExUnit.Case, async: true

  defmodule PassThroughUpgradeTransport do
    @behaviour ThousandIsland.Transport
    defdelegate listen(port, opts), to: ThousandIsland.Transports.TCP
    defdelegate accept(lsock), to: ThousandIsland.Transports.TCP
    defdelegate handshake(sock), to: ThousandIsland.Transports.TCP
    defdelegate handshake(sock, timeout), to: ThousandIsland.Transports.TCP
    def upgrade(sock, _opts), do: {:ok, sock}
    defdelegate controlling_process(sock, pid), to: ThousandIsland.Transports.TCP
    defdelegate recv(sock, len, timeout), to: ThousandIsland.Transports.TCP
    defdelegate send(sock, data), to: ThousandIsland.Transports.TCP
    defdelegate sendfile(sock, f, o, l), to: ThousandIsland.Transports.TCP
    defdelegate getopts(sock, opts), to: ThousandIsland.Transports.TCP
    defdelegate setopts(sock, opts), to: ThousandIsland.Transports.TCP
    defdelegate shutdown(sock, way), to: ThousandIsland.Transports.TCP
    defdelegate close(sock), to: ThousandIsland.Transports.TCP
    defdelegate sockname(sock), to: ThousandIsland.Transports.TCP
    defdelegate peername(sock), to: ThousandIsland.Transports.TCP
    defdelegate peercert(sock), to: ThousandIsland.Transports.TCP
    defdelegate secure?(), to: ThousandIsland.Transports.TCP
    defdelegate getstat(sock), to: ThousandIsland.Transports.TCP
    defdelegate negotiated_protocol(sock), to: ThousandIsland.Transports.TCP
    defdelegate connection_information(sock), to: ThousandIsland.Transports.TCP
  end

  defmodule SwitchHandler do
    use ThousandIsland.Handler

    @impl ThousandIsland.Handler
    def handle_connection(_socket, %{parent: parent, mode: mode} = state) do
      send(parent, {:handler, self()})
      case mode do
        :default -> {:switch_transport, {PassThroughUpgradeTransport, []}, state}
        {:one_shot, ms} -> {:switch_transport, {PassThroughUpgradeTransport, []}, state, ms}
        {:persistent, ms} -> {:switch_transport, {PassThroughUpgradeTransport, []}, state, {:persistent, ms}}
      end
    end

    @impl ThousandIsland.Handler
    def handle_timeout(_socket, %{parent: parent} = state) do
      send(parent, :handle_timeout_called)
      state
    end

    @impl ThousandIsland.Handler
    def handle_error(reason, _socket, %{parent: parent} = state) do
      send(parent, {:handle_error_called, reason})
      state
    end
  end

  for {label, mode, read_timeout} <- [
        {"default timeout", :default, 30},
        {"one-shot timeout", {:one_shot, 30}, 5_000},
        {"persistent timeout", {:persistent, 30}, 5_000}
      ] do
    test "switch_transport #{label} triggers handle_timeout without crashing on unhandled :timeout" do
      server =
        start_supervised!({ThousandIsland,
          port: 0,
          num_acceptors: 1,
          read_timeout: unquote(read_timeout),
          handler_module: SwitchHandler,
          handler_options: %{parent: self(), mode: unquote(Macro.escape(mode))}})

      {:ok, {_ip, port}} = ThousandIsland.listener_info(server)
      {:ok, client} = :gen_tcp.connect(~c"127.0.0.1", port, [:binary, active: false])
      on_exit(fn -> :gen_tcp.close(client) end)

      assert_receive {:handler, hpid}, 1_000
      ref = Process.monitor(hpid)
      assert_receive {:DOWN, ^ref, :process, ^hpid, {:shutdown, :read_timeout}}, 1_000
      assert_receive :handle_timeout_called, 100
      refute_receive {:handle_error_called, _}, 50
    end
  end
end
