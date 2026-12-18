// ============================================================================
// GearShare Supabase Edge Function: razorpay-checkout
// ============================================================================
// Deploy & Secrets Setup:
//   1. supabase secrets set RAZORPAY_KEY_ID="rzp_test_xxxxxxxxxxxx"
//   2. supabase secrets set RAZORPAY_KEY_SECRET="your_razorpay_key_secret"
//   3. supabase secrets set SUPABASE_URL="https://your-project.supabase.co"
//   4. supabase secrets set SUPABASE_SERVICE_ROLE_KEY="your_service_role_key"
//   5. supabase functions deploy razorpay-checkout
//
// Security:
//   - RAZORPAY_KEY_SECRET never leaves this server-side Edge Function.
//   - Primary Razorpay merchant account receives the flat ₹12 GearShare fee
//     (auto-settled to your Razorpay-linked savings account).
//   - Lender's rental amount is placed on hold (`on_hold: true` via Razorpay
//     Route) until the 4-point Pickup Handover Check-In is verified.
//   - Security deposit uses a Razorpay UPI One-Time Mandate (₹0 debited upfront)
//     and is unblocked immediately upon Return Handover sign-off.
// ============================================================================

import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const FLAT_PLATFORM_FEE_INR = 12;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface CheckoutPayload {
  action:
    | "createOrderAndMandate"
    | "releaseHeldRentOnPickup"
    | "releaseDepositAndSettleRent";
  bookingId?: string;
  itemId?: string;
  rentInr?: number;
  depositInr?: number;
  lenderUpiId?: string;
  lenderAccountId?: string; // Razorpay Route Linked Account ID (acc_...)
  borrowerName?: string;
  borrowerPhone?: string;
  transferId?: string;
  mandateId?: string;
}

function razorpayAuthHeader(keyId: string, keySecret: string): string {
  const credentials = btoa(`${keyId}:${keySecret}`);
  return `Basic ${credentials}`;
}

serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const keyId = Deno.env.get("RAZORPAY_KEY_ID") ?? "";
    const keySecret = Deno.env.get("RAZORPAY_KEY_SECRET") ?? "";
    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

    if (!keyId || !keySecret) {
      return new Response(
        JSON.stringify({
          error:
            "Missing RAZORPAY_KEY_ID or RAZORPAY_KEY_SECRET in Supabase Edge Function secrets.",
        }),
        {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const auth = razorpayAuthHeader(keyId, keySecret);
    const body = (await req.json()) as CheckoutPayload;
    const supabase =
      supabaseUrl && serviceRoleKey
        ? createClient(supabaseUrl, serviceRoleKey)
        : null;

    // ------------------------------------------------------------------------
    // 1. CREATE ORDER (Rent + ₹12 Platform Fee) & DEPOSIT UPI MANDATE
    // ------------------------------------------------------------------------
    if (body.action === "createOrderAndMandate") {
      const rentInr = Math.max(0, Math.round(body.rentInr ?? 0));
      const depositInr = Math.max(500, Math.round(body.depositInr ?? 500));
      const totalPayablePaise = (rentInr + FLAT_PLATFORM_FEE_INR) * 100;
      const rentPaise = rentInr * 100;
      const depositPaise = depositInr * 100;

      // Build Razorpay Order with Route split when lender has a linked acc_...
      // ₹12 (1200 paise) remains in primary GearShare merchant account -> linked savings account.
      // Lender's rent stays `on_hold: true` in escrow until pickup handover passes.
      const orderRequest: Record<string, unknown> = {
        amount: totalPayablePaise,
        currency: "INR",
        receipt: `gs_${body.bookingId ?? Date.now()}`,
        notes: {
          booking_id: body.bookingId ?? "",
          item_id: body.itemId ?? "",
          platform_fee_inr: String(FLAT_PLATFORM_FEE_INR),
          rent_inr: String(rentInr),
          lender_upi_id: body.lenderUpiId ?? "",
          deposit_mandate_inr: String(depositInr),
        },
      };

      if (body.lenderAccountId && rentPaise > 0) {
        orderRequest.transfers = [
          {
            account: body.lenderAccountId,
            amount: rentPaise,
            currency: "INR",
            on_hold: true,
            notes: {
              escrow_reason: "Held until 4-point pickup handover check-in",
              lender_upi: body.lenderUpiId ?? "",
            },
          },
        ];
      }

      const orderRes = await fetch("https://api.razorpay.com/v1/orders", {
        method: "POST",
        headers: {
          Authorization: auth,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(orderRequest),
      });
      const orderJson = await orderRes.json();

      if (!orderRes.ok) {
        return new Response(JSON.stringify({ error: orderJson }), {
          status: orderRes.status,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      // Create Razorpay UPI One-Time Mandate Order for Deposit Pre-Auth Block
      // (`₹0` deducted upfront; only blocked against borrower's UPI mandate cap).
      const mandateOrderRes = await fetch("https://api.razorpay.com/v1/orders", {
        method: "POST",
        headers: {
          Authorization: auth,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          amount: depositPaise,
          currency: "INR",
          method: "upi",
          receipt: `gs_mandate_${body.bookingId ?? Date.now()}`,
          token: {
            max_amount: depositPaise,
            frequency: "as_presented",
            expire_at: Math.floor(Date.now() / 1000) + 60 * 60 * 24 * 30,
          },
          notes: {
            type: "security_deposit_mandate",
            booking_id: body.bookingId ?? "",
            borrower_phone: body.borrowerPhone ?? "",
          },
        }),
      });
      const mandateJson = await mandateOrderRes.json();

      return new Response(
        JSON.stringify({
          orderId: orderJson.id,
          amountPaise: totalPayablePaise,
          platformFeeInr: FLAT_PLATFORM_FEE_INR,
          rentEscrowInr: rentInr,
          mandateOrderId: mandateJson.id ?? `mandate_${Date.now()}`,
          depositInr,
          escrowStatus: "Held",
        }),
        {
          status: 200,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    // ------------------------------------------------------------------------
    // 2. RELEASE HELD RENT ON 4-POINT PICKUP HANDOVER VERIFICATION
    // ------------------------------------------------------------------------
    if (body.action === "releaseHeldRentOnPickup") {
      if (body.transferId) {
        await fetch(
          `https://api.razorpay.com/v1/transfers/${body.transferId}`,
          {
            method: "PATCH",
            headers: {
              Authorization: auth,
              "Content-Type": "application/json",
            },
            body: JSON.stringify({ on_hold: false }),
          },
        );
      }

      if (supabase && body.bookingId) {
        await supabase
          .from("rental_contracts")
          .update({ pickup_verified_at: new Date().toISOString() })
          .eq("id", body.bookingId);
      }

      return new Response(
        JSON.stringify({
          status: "rent_released_to_lender",
          transferId: body.transferId ?? null,
        }),
        {
          status: 200,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    // ------------------------------------------------------------------------
    // 3. SAFE RETURN SIGN-OFF: UNBLOCK DEPOSIT MANDATE & SETTLE HELD RENT
    // ------------------------------------------------------------------------
    if (body.action === "releaseDepositAndSettleRent") {
      if (body.mandateId) {
        await fetch(
          `https://api.razorpay.com/v1/mandates/${body.mandateId}/cancel`,
          {
            method: "POST",
            headers: {
              Authorization: auth,
              "Content-Type": "application/json",
            },
          },
        );
      }

      if (body.transferId) {
        await fetch(
          `https://api.razorpay.com/v1/transfers/${body.transferId}`,
          {
            method: "PATCH",
            headers: {
              Authorization: auth,
              "Content-Type": "application/json",
            },
            body: JSON.stringify({ on_hold: false }),
          },
        );
      }

      if (supabase && body.bookingId) {
        await supabase
          .from("rental_contracts")
          .update({
            deposit_status: "Released",
            return_verified_at: new Date().toISOString(),
          })
          .eq("id", body.bookingId);
      }

      return new Response(
        JSON.stringify({
          status: "deposit_unblocked_and_rent_settled",
          depositStatus: "Released",
          mandateId: body.mandateId ?? null,
          transferId: body.transferId ?? null,
        }),
        {
          status: 200,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    return new Response(JSON.stringify({ error: "Unsupported action" }), {
      status: 400,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(
      JSON.stringify({ error: (err as Error).message ?? "Unknown error" }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});
