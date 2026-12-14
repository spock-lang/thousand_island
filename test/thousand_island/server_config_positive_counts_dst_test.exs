defmodule ThousandIsland.ServerConfigPositiveCountsDstTest do
  use ExUnit.Case, async: true

  test "ServerConfig.new/1 rejects non-positive num_acceptors and num_listen_sockets" do
    assert_raise ArgumentError, fn ->
      ThousandIsland.ServerConfig.new(handler_module: __MODULE__, num_acceptors: 0, num_listen_sockets: 0)
    end

    assert_raise ArgumentError, fn ->
      ThousandIsland.ServerConfig.new(handler_module: __MODULE__, num_acceptors: 2, num_listen_sockets: 0)
    end

    assert_raise ArgumentError, fn ->
      ThousandIsland.ServerConfig.new(handler_module: __MODULE__, num_acceptors: -1, num_listen_sockets: -1)
    end
  end
end
