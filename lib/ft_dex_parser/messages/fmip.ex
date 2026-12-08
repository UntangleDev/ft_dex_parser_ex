defmodule FtDexParser.Messages.FMIP do
  @moduledoc """
  Parser and struct for `FMIP` (version `003`) — MMI Issuance Details Response
  (Template `CT0200`, Chapter 5.8.7 of FTDex V29.0).

  Returned by CREST in response to `FMIQ` with the MMI issuance details and up to 10 optional `coupon_payments` occurrences (`%FtDexParser.Messages.CT0200.CouponPayment{}`, terminated by mandatory `:18A:`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.{CT0001, CT0200}
  alias FtDexParser.Messages.CT0200.CouponPayment

  @enforce_keys [
    :header,
    :isin,
    :mmi_issue_reference,
    :mmi_primary_issuer_id,
    :mmi_issuing_agent_id,
    :mmi_paying_agent_id,
    :security_start_date,
    :instrument_type,
    :nominal_amount_of_issue,
    :minimum_transfer_amount,
    :units_of_transfer,
    :maturity_call_date,
    :actual_maturity_date,
    :early_redemption,
    :basis,
    :dividend_rate_type,
    :payment_frequency,
    :previous_payment_date,
    :london_cd,
    :coupon_payments
  ]
  defstruct [
    :header,
    :isin,
    :mmi_issue_reference,
    :mmi_primary_issuer_id,
    :mmi_secondary_issuer_id,
    :mmi_issuing_agent_id,
    :mmi_paying_agent_id,
    :security_start_date,
    :instrument_type,
    :nominal_amount_of_issue,
    :minimum_transfer_amount,
    :units_of_transfer,
    :maturity_call_date,
    :actual_maturity_date,
    :early_redemption,
    :basis,
    :dividend_rate_type,
    :payment_frequency,
    :previous_payment_date,
    :guarantor,
    :london_cd,
    :mmi_description,
    :country_of_law,
    coupon_payments: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          mmi_issue_reference: String.t(),
          mmi_primary_issuer_id: String.t(),
          mmi_secondary_issuer_id: String.t() | nil,
          mmi_issuing_agent_id: String.t(),
          mmi_paying_agent_id: String.t(),
          security_start_date: Date.t(),
          instrument_type: String.t(),
          nominal_amount_of_issue: Money.t(),
          minimum_transfer_amount: Decimal.t(),
          units_of_transfer: Decimal.t(),
          maturity_call_date: Date.t(),
          actual_maturity_date: Date.t(),
          early_redemption: boolean(),
          basis: String.t(),
          dividend_rate_type: String.t(),
          payment_frequency: String.t(),
          previous_payment_date: Date.t(),
          guarantor: String.t() | nil,
          london_cd: boolean(),
          mmi_description: String.t() | nil,
          country_of_law: String.t() | nil,
          coupon_payments: [CouponPayment.t()]
        }

  @template CT0001.build_template([
              {:isin, :required},
              {:mmi_issue_reference, :required},
              {:mmi_primary_issuer_id, :required},
              {:mmi_secondary_issuer_id, :optional},
              {:mmi_issuing_agent_id, :required},
              {:mmi_paying_agent_id, :required},
              {:security_start_date, :required},
              {:instrument_type, :required},
              {:nominal_amount_of_issue, :required},
              {:minimum_transfer_amount, :required},
              {:units_of_transfer, :required},
              {:maturity_call_date, :required},
              {:actual_maturity_date, :required},
              {:early_redemption, :required},
              {:basis, :required},
              {:dividend_rate_type, :required},
              {:payment_frequency, :required},
              {:previous_payment_date, :required},
              {:guarantor, :optional},
              {:london_cd, :required},
              {:mmi_description, :optional},
              {:country_of_law, :optional},
              {:block, :coupon_payments, 0,
               [
                 {:corporate_action_number, :optional},
                 {:payment_date, :optional},
                 {:actual_payment_date, :optional},
                 {:dividend_rate, :optional}
               ]}
            ])

  @doc false
  def __template__(3), do: @template

  @doc """
  Parses an `FMIP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FMIP",
             versions: [3],
             direction: :response,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, attrs |> Map.put(:header, header) |> CT0200.cast_blocks())}
    end
  end

  Compiler.defbody(:parse_body, @template, blocks: %{coupon_payments: {:struct, CouponPayment}})

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "FMIP",
          version: 3,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
