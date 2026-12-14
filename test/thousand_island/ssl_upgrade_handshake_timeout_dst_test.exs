defmodule ThousandIsland.SSLUpgradeHandshakeTimeoutDstTest do
  use ExUnit.Case, async: true

  defmodule StartTLSHandler do
    use ThousandIsland.Handler

    @impl ThousandIsland.Handler
    def handle_connection(_socket, opts) do
      {:switch_transport, {ThousandIsland.Transports.SSL, opts[:ssl_opts]}, opts}
    end

    @impl ThousandIsland.Handler
    def handle_error(reason, _socket, opts) do
      send(opts[:notify], {:upgrade_error, reason})
      :ok
    end
  end

  test "stalled STARTTLS client times out according to handshake_timeout during SSL upgrade" do
    ssl_opts = [certfile: Path.join(__DIR__, "../support/cert.pem"), keyfile: Path.join(__DIR__, "../support/key.pem")]
    server = start_supervised!({ThousandIsland, port: 0, num_acceptors: 1, handshake_timeout: 50, handler_module: StartTLSHandler, handler_options: [ssl_opts: ssl_opts, notify: self()]})
    {:ok, {_ip, port}} = ThousandIsland.listener_info(server)

    {:ok, client} = :gen_tcp.connect(~c"127.0.0.1", port, [:binary, active: false])
    on_exit(fn -> :gen_tcp.close(client) end)

    assert_receive {:upgrade_error, :timeout}, 300
  end
end
