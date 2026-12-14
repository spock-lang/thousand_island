defmodule ThousandIsland.TransportResolveRawOptionsRegressionTest do
  use ExUnit.Case, async: true

  test "resolve_options/1 preserves distinct :raw 4-tuple socket options without crashing" do
    opt1 = {:raw, 6, 4, <<60::32-native>>}
    opt2 = {:raw, 6, 5, <<10::32-native>>}
    opt1_dup = {:raw, 6, 4, <<120::32-native>>}

    resolved = ThousandIsland.Transport.resolve_options([opt1, opt2, opt1_dup, :inet])

    assert opt1 in resolved
    assert opt2 in resolved
    refute opt1_dup in resolved
    assert :inet in resolved
  end
end
