defmodule FtDexParser.MixProject do
  use Mix.Project

  @version "0.2.0"
  @source_url "https://github.com/UntangleDev/ft_dex_parser_ex"

  def project do
    [
      app: :ft_dex_parser,
      version: @version,
      elixir: "~> 1.20",
      description: description(),
      package: package(),
      docs: docs(),
      source_url: @source_url,
      homepage_url: @source_url,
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
  defp description do
    "Elixir parser, wire encoder, and streaming decoder for the Euroclear UK & International (CREST) File Transfer Data Exchange (FT DEX) v29.0 messaging format."
  end

  defp package do
    [
      licenses: ["Apache-2.0"],
      links: %{
        "GitHub" => @source_url,
        "Changelog" => "#{@source_url}/blob/main/CHANGELOG.md"
      },
      files: ~w(lib .formatter.exs mix.exs README.md CHANGELOG.md LICENSE)
    ]
  end

  defp docs do
    [
      main: "readme",
      source_ref: "v#{@version}",
      source_url: @source_url,
      extras: ["README.md", "CHANGELOG.md", "LICENSE"],
      groups_for_modules: [
        "Envelope & Core": [
          FtDexParser,
          FtDexParser.Encoder,
          FtDexParser.File,
          FtDexParser.Header,
          FtDexParser.Trailer,
          FtDexParser.CrestHeader,
          FtDexParser.RawSubMessage,
          FtDexParser.Field,
          FtDexParser.Template,
          FtDexParser.Types,
          FtDexParser.Money,
          FtDexParser.Error
        ],
        "Ch. 5 – Securities": [
          FtDexParser.Messages.CT0001,
          FtDexParser.Messages.FSEQ,
          FtDexParser.Messages.FSEP,
          FtDexParser.Messages.FSPQ,
          FtDexParser.Messages.FSPP,
          FtDexParser.Messages.FSFQ,
          FtDexParser.Messages.FSFP,
          FtDexParser.Messages.FXSQ,
          FtDexParser.Messages.FXSP,
          FtDexParser.Messages.FSDQ,
          FtDexParser.Messages.FSDP,
          FtDexParser.Messages.FXRQ,
          FtDexParser.Messages.FXRP,
          FtDexParser.Messages.FCPQ,
          FtDexParser.Messages.FCPP,
          FtDexParser.Messages.FIIQ,
          FtDexParser.Messages.FIIP,
          FtDexParser.Messages.CT0200,
          FtDexParser.Messages.CT0200.CouponPayment,
          FtDexParser.Messages.FMIN,
          FtDexParser.Messages.FMIA,
          FtDexParser.Messages.FMID,
          FtDexParser.Messages.FMIQ,
          FtDexParser.Messages.FMIP
        ],
        "Ch. 6 – Participants": [
          FtDexParser.Messages.CT0007,
          FtDexParser.Messages.CT0007.InvestorName,
          FtDexParser.Messages.GPAN,
          FtDexParser.Messages.GPAD,
          FtDexParser.Messages.GPAQ,
          FtDexParser.Messages.GPAP,
          FtDexParser.Messages.GPTQ,
          FtDexParser.Messages.GPTP,
          FtDexParser.Messages.GPVQ,
          FtDexParser.Messages.GPRQ,
          FtDexParser.Messages.GPRP,
          FtDexParser.Messages.GPAA,
          FtDexParser.Messages.GTSQ,
          FtDexParser.Messages.GTSP,
          FtDexParser.Messages.GCCQ,
          FtDexParser.Messages.GCCP,
          FtDexParser.Messages.QSPQ,
          FtDexParser.Messages.QSPP,
          FtDexParser.Messages.GTPQ,
          FtDexParser.Messages.GTPP,
          FtDexParser.Messages.GIRQ,
          FtDexParser.Messages.GIRP,
          FtDexParser.Messages.GIEQ,
          FtDexParser.Messages.GIEP
        ],
        "Ch. 7 – Member Accounts": [
          FtDexParser.Messages.CT0010,
          FtDexParser.Messages.IMAN,
          FtDexParser.Messages.IMAA,
          FtDexParser.Messages.IMAD,
          FtDexParser.Messages.IMAQ,
          FtDexParser.Messages.IMAP,
          FtDexParser.Messages.IMRQ,
          FtDexParser.Messages.IMRP,
          FtDexParser.Messages.IDIQ,
          FtDexParser.Messages.IDIP,
          FtDexParser.Messages.IDIA,
          FtDexParser.Messages.INOQ,
          FtDexParser.Messages.INOP,
          FtDexParser.Messages.INOA,
          FtDexParser.Messages.IVOA,
          FtDexParser.Messages.IVOQ,
          FtDexParser.Messages.IVOP,
          FtDexParser.Messages.KVAQ,
          FtDexParser.Messages.KVAP,
          FtDexParser.Messages.IASQ,
          FtDexParser.Messages.IASP,
          FtDexParser.Messages.IASA
        ],
        "Ch. 8 – Caps & CMAs": [
          FtDexParser.Messages.CT0011,
          FtDexParser.Messages.JCPN,
          FtDexParser.Messages.JCPA,
          FtDexParser.Messages.JCPD,
          FtDexParser.Messages.JCBD,
          FtDexParser.Messages.JCPQ,
          FtDexParser.Messages.JCPP,
          FtDexParser.Messages.JCSA,
          FtDexParser.Messages.JCUQ,
          FtDexParser.Messages.JCUP,
          FtDexParser.Messages.JCMN,
          FtDexParser.Messages.JCMA,
          FtDexParser.Messages.JCMQ,
          FtDexParser.Messages.JCMP
        ],
        "CT0002 & CT0048 – Corporate Actions": [
          FtDexParser.Messages.CT0002,
          FtDexParser.Messages.CT0002.Benefit,
          FtDexParser.Messages.KCAQ,
          FtDexParser.Messages.KCAP,
          FtDexParser.Messages.ACON,
          FtDexParser.Messages.ACOD,
          FtDexParser.Messages.ACOQ,
          FtDexParser.Messages.ACOP
        ],
        "CT0075–CT0076 – Meetings & Results": [
          FtDexParser.Messages.CT0075,
          FtDexParser.Messages.CT0075.ParticipationMethod,
          FtDexParser.Messages.CT0075.ProxyAppointment,
          FtDexParser.Messages.CT0075.Resolution,
          FtDexParser.Messages.CT0075.Deadline,
          FtDexParser.Messages.CT0075.ResolutionResult,
          FtDexParser.Messages.KMAN,
          FtDexParser.Messages.KMAA,
          FtDexParser.Messages.KMAD,
          FtDexParser.Messages.KMAQ,
          FtDexParser.Messages.KMAP,
          FtDexParser.Messages.KMRA,
          FtDexParser.Messages.KMRQ,
          FtDexParser.Messages.KMRP
        ],
        "CT0083–CT0086 & CT0230–CT0231 – Proxy Voting": [
          FtDexParser.Messages.CT0083,
          FtDexParser.Messages.CT0083.VotingInstruction,
          FtDexParser.Messages.CT0083.Selection,
          FtDexParser.Messages.CT0083.ExecutionVote,
          FtDexParser.Messages.KPIN,
          FtDexParser.Messages.KPIA,
          FtDexParser.Messages.KPID,
          FtDexParser.Messages.KPIP,
          FtDexParser.Messages.KPIQ,
          FtDexParser.Messages.KPHQ,
          FtDexParser.Messages.KPSQ,
          FtDexParser.Messages.KPSP,
          FtDexParser.Messages.KAHQ,
          FtDexParser.Messages.KAHP,
          FtDexParser.Messages.KPAQ,
          FtDexParser.Messages.KVCN,
          FtDexParser.Messages.KVCA,
          FtDexParser.Messages.KVCP,
          FtDexParser.Messages.KVCQ
        ],
        "CT0204 – Dividend Elections": [
          FtDexParser.Messages.KMIN,
          FtDexParser.Messages.KMIA,
          FtDexParser.Messages.KMID,
          FtDexParser.Messages.KMIQ,
          FtDexParser.Messages.KMIP,
          FtDexParser.Messages.KMHQ,
          FtDexParser.Messages.KMHP
        ],
        "CT0020 – Core Transactions": [
          FtDexParser.Messages.CT0020,
          FtDexParser.Messages.CT0020.Participant,
          FtDexParser.Messages.CT0020.StockMovement,
          FtDexParser.Messages.CT0020.CashMovement,
          FtDexParser.Messages.CT0020.CrossBorderParty,
          FtDexParser.Messages.ADVN,
          FtDexParser.Messages.AATN,
          FtDexParser.Messages.ACDN,
          FtDexParser.Messages.ALNN,
          FtDexParser.Messages.ARAN,
          FtDexParser.Messages.ASDN,
          FtDexParser.Messages.ASWN,
          FtDexParser.Messages.ATEN,
          FtDexParser.Messages.AFEN,
          FtDexParser.Messages.AUSN,
          FtDexParser.Messages.ARTN,
          FtDexParser.Messages.AXDN,
          FtDexParser.Messages.ARCN,
          FtDexParser.Messages.ASTN,
          FtDexParser.Messages.AESN,
          FtDexParser.Messages.ARPN,
          FtDexParser.Messages.ASBN,
          FtDexParser.Messages.APYN,
          FtDexParser.Messages.ATXA,
          FtDexParser.Messages.ATXD,
          FtDexParser.Messages.ATXP,
          FtDexParser.Messages.ATSQ
        ],
        "CT0023–CT0102 – Transaction Enquiries": [
          FtDexParser.Messages.ATXQ,
          FtDexParser.Messages.ATXQ.Selection,
          FtDexParser.Messages.ATHQ,
          FtDexParser.Messages.ATSP,
          FtDexParser.Messages.ASMQ,
          FtDexParser.Messages.ASMP,
          FtDexParser.Messages.AFTQ,
          FtDexParser.Messages.AFTP
        ],
        "Ch. 11 – Deliveries By Value": [
          FtDexParser.Messages.CT0031,
          FtDexParser.Messages.CT0031.Participant,
          FtDexParser.Messages.NDDN,
          FtDexParser.Messages.NDDA,
          FtDexParser.Messages.NDDD,
          FtDexParser.Messages.NDDQ,
          FtDexParser.Messages.NDDP,
          FtDexParser.Messages.NSDQ,
          FtDexParser.Messages.NSDP,
          FtDexParser.Messages.NVTQ,
          FtDexParser.Messages.NVTP,
          FtDexParser.Messages.NVDQ,
          FtDexParser.Messages.NVDP,
          FtDexParser.Messages.NTAN,
          FtDexParser.Messages.NTAA,
          FtDexParser.Messages.NTAQ,
          FtDexParser.Messages.NTAP,
          FtDexParser.Messages.NTTQ,
          FtDexParser.Messages.NTTP
        ],
        "Ch. 15 – Other Transaction Messages": [
          FtDexParser.Messages.ASCN,
          FtDexParser.Messages.ASCD,
          FtDexParser.Messages.ABAN,
          FtDexParser.Messages.ABAN.Acceptance,
          FtDexParser.Messages.ACXQ,
          FtDexParser.Messages.ACXP,
          FtDexParser.Messages.ATMQ,
          FtDexParser.Messages.ATMP,
          FtDexParser.Messages.AEAN,
          FtDexParser.Messages.AEAD,
          FtDexParser.Messages.AEAD.Rejection,
          FtDexParser.Messages.AVCA
        ],
        "Ch. 16 – Cash Positions & Postings": [
          FtDexParser.Messages.CCPQ,
          FtDexParser.Messages.CCPP,
          FtDexParser.Messages.CMPQ,
          FtDexParser.Messages.CMPP,
          FtDexParser.Messages.CBPQ,
          FtDexParser.Messages.CBPP,
          FtDexParser.Messages.EBPQ,
          FtDexParser.Messages.EBPP,
          FtDexParser.Messages.ECPQ,
          FtDexParser.Messages.ECPP
        ],
        "CT0003 – Stock Balances": [
          FtDexParser.Messages.BSBQ,
          FtDexParser.Messages.BSBP,
          FtDexParser.Messages.BEBQ,
          FtDexParser.Messages.BEBP,
          FtDexParser.Messages.BSRQ,
          FtDexParser.Messages.BSRP,
          FtDexParser.Messages.BCBQ,
          FtDexParser.Messages.BCBP,
          FtDexParser.Messages.BSCQ,
          FtDexParser.Messages.BSCP
        ],
        "CT0005 – Stock Postings": [
          FtDexParser.Messages.DSPQ,
          FtDexParser.Messages.DSPP,
          FtDexParser.Messages.DEPQ,
          FtDexParser.Messages.DEPP,
          FtDexParser.Messages.AOCQ,
          FtDexParser.Messages.AOCP
        ],
        "CT0064–CT0216 – Other Stock Balances": [
          FtDexParser.Messages.BRBQ,
          FtDexParser.Messages.BRBP,
          FtDexParser.Messages.KVSQ,
          FtDexParser.Messages.KVSP,
          FtDexParser.Messages.BFGQ,
          FtDexParser.Messages.BFGP
        ],
        "Ch. 18 – Open Balances & Transactions": [
          FtDexParser.Messages.BOSQ,
          FtDexParser.Messages.BOSP,
          FtDexParser.Messages.BOCQ,
          FtDexParser.Messages.BOCP,
          FtDexParser.Messages.AOTQ,
          FtDexParser.Messages.AOTP,
          FtDexParser.Messages.AUTQ,
          FtDexParser.Messages.AUTP
        ],
        "CT0018 – Register Update Requests": [
          FtDexParser.Messages.CT0018,
          FtDexParser.Messages.CT0018.Certificate,
          FtDexParser.Messages.CT0018.Investor,
          FtDexParser.Messages.LRRA,
          FtDexParser.Messages.LRRQ,
          FtDexParser.Messages.LSDP,
          FtDexParser.Messages.LSWP,
          FtDexParser.Messages.LPPP,
          FtDexParser.Messages.LCRP,
          FtDexParser.Messages.LRAP,
          FtDexParser.Messages.LSTP,
          FtDexParser.Messages.LSRP
        ],
        "CT0021 – Register Reconciliation": [
          FtDexParser.Messages.MRSQ,
          FtDexParser.Messages.MRAQ,
          FtDexParser.Messages.MRCQ,
          FtDexParser.Messages.MRXQ
        ],
        "CT0220–CT0222 – Registrar Control Totals": [
          FtDexParser.Messages.AUBN,
          FtDexParser.Messages.AUBD,
          FtDexParser.Messages.CT0221,
          FtDexParser.Messages.AUBQ,
          FtDexParser.Messages.AUBP,
          FtDexParser.Messages.ABTQ,
          FtDexParser.Messages.ABTP
        ],
        "CT0226–CT0227 – Security Reconciliation": [
          FtDexParser.Messages.FSRQ,
          FtDexParser.Messages.FSRP
        ],
        "CT0014 – File Changes": [
          FtDexParser.Messages.QFCQ
        ],
        "CT0015 – Status & File-Ack": [
          FtDexParser.Messages.OFTQ,
          FtDexParser.Messages.OFTP,
          FtDexParser.Messages.OFNP,
          FtDexParser.Messages.OFIQ,
          FtDexParser.Messages.OAKP,
          FtDexParser.Messages.ONKP
        ],
        "CT0009 – Investor Details": [
          FtDexParser.Messages.HIDA,
          FtDexParser.Messages.HIAA,
          FtDexParser.Messages.HPIA
        ],
        "Ch. 30 – Transaction Reports": [
          FtDexParser.Messages.CT0212,
          FtDexParser.Messages.CT0212.Selection,
          FtDexParser.Messages.ATRQ,
          FtDexParser.Messages.ATRP,
          FtDexParser.Messages.ATRD,
          FtDexParser.Messages.ARSQ,
          FtDexParser.Messages.ARSP
        ]
      ]
    ]
  end

  defp deps do
    [
      {:decimal, "~> 3.2"},
      {:stream_data, "~> 1.4", only: [:dev, :test]},
      {:benchee, "~> 1.5", only: :dev, runtime: false},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false}
    ]
  end
end
