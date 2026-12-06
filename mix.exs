defmodule FtDexParser.MixProject do
  use Mix.Project

  def project do
    [
      app: :ft_dex_parser,
      version: "0.1.0",
      elixir: "~> 1.20",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:decimal, "~> 3.2"},
      {:stream_data, "~> 1.4", only: [:dev, :test]},
      {:benchee, "~> 1.5", only: :dev, runtime: false}
    ]
  end
end
