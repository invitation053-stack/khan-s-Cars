// Supabase Edge Function: admin-users
// Lets a signed-in ADMIN create users, change roles, reset passwords and delete users.
// Deploy:  supabase functions deploy admin-users
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};
const out = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  const url = Deno.env.get("SUPABASE_URL")!;
  const caller = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
  });
  const { data: { user } } = await caller.auth.getUser();
  if (!user) return out({ error: "Please sign in again." }, 401);

  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: me } = await admin.from("profiles").select("role").eq("id", user.id).single();
  if (me?.role !== "admin") return out({ error: "Only admins can manage users." }, 403);

  let b: any;
  try { b = await req.json(); } catch { return out({ error: "Bad request." }, 400); }

  const adminCount = async () =>
    (await admin.from("profiles").select("id", { count: "exact", head: true }).eq("role", "admin")).count ?? 0;
  const isAdminUser = async (id: string) =>
    (await admin.from("profiles").select("role").eq("id", id).single()).data?.role === "admin";

  switch (b.action) {
    case "create": {
      const email = String(b.email || "").trim().toLowerCase();
      const password = String(b.password || "");
      const role = b.role === "admin" ? "admin" : "staff";
      if (!/^\S+@\S+\.\S+$/.test(email)) return out({ error: "Enter a valid email address." }, 400);
      if (password.length < 8) return out({ error: "Password must be at least 8 characters." }, 400);
      const { data, error } = await admin.auth.admin.createUser({
        email, password, email_confirm: true, user_metadata: { name: b.name || "" },
      });
      if (error) return out({ error: error.message }, 400);
      await admin.from("profiles").upsert({ id: data.user.id, email, name: b.name || "", role });
      return out({ ok: true });
    }
    case "set_role": {
      const role = b.role === "admin" ? "admin" : "staff";
      if (b.id === user.id) return out({ error: "You can't change your own role." }, 400);
      if (role !== "admin" && (await isAdminUser(b.id)) && (await adminCount()) <= 1)
        return out({ error: "There must be at least one admin." }, 400);
      const { error } = await admin.from("profiles").update({ role }).eq("id", b.id);
      return error ? out({ error: error.message }, 400) : out({ ok: true });
    }
    case "reset_password": {
      const password = String(b.password || "");
      if (password.length < 8) return out({ error: "Password must be at least 8 characters." }, 400);
      const { error } = await admin.auth.admin.updateUserById(b.id, { password });
      return error ? out({ error: error.message }, 400) : out({ ok: true });
    }
    case "delete": {
      if (b.id === user.id) return out({ error: "You can't delete your own account." }, 400);
      if ((await isAdminUser(b.id)) && (await adminCount()) <= 1)
        return out({ error: "There must be at least one admin." }, 400);
      const { error } = await admin.auth.admin.deleteUser(b.id);
      return error ? out({ error: error.message }, 400) : out({ ok: true });
    }
    default:
      return out({ error: "Unknown action." }, 400);
  }
});
