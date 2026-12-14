import { createClient } from 'npm:@supabase/supabase-js@2';
import { JWT } from 'npm:google-auth-library@9';

const env = (k: string) => Deno.env.get(k)!;

Deno.serve(async (req) => {
  const db = createClient(env('SUPABASE_URL'), env('SUPABASE_SERVICE_ROLE_KEY'));
  const jwt = (req.headers.get('Authorization') ?? '').replace('Bearer ', '');
  const { data: { user } } = await db.auth.getUser(jwt);
  const { id } = await req.json();
  const { data: c } = await db.from('circulars').select().eq('id', id).single();
  // Only the staff member who published the circular can trigger its notification.
  const { data: me } = await db.from('profiles').select('role').eq('id', user?.id).single();
  if (!c || c.created_by !== user?.id || me?.role === 'student') return new Response('Forbidden', { status: 403 });

  let q = db.from('device_tokens').select('token, profiles!inner(class_name, department, role)')
    .eq('profiles.role', 'student');
  if (c.target_class !== 'ALL') q = q.eq('profiles.class_name', c.target_class);
  if (c.department !== 'ALL') q = q.eq('profiles.department', c.department);
  const { data: rows, error } = await q;
  if (error) return new Response(error.message, { status: 500 });

  const sa = JSON.parse(env('FCM_SERVICE_ACCOUNT'));
  const { access_token } = await new JWT({
    email: sa.client_email, key: sa.private_key,
    scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
  }).authorize();

  let sent = 0;
  for (const { token } of rows ?? []) {
    const r = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${access_token}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ message: {
        token,
        notification: { title: `${c.priority === 'Urgent' ? 'URGENT: ' : ''}${c.title}`, body: c.gist },
        data: { circularId: c.id },
        android: { priority: 'high' },
      } }),
    });
    if (r.ok) sent++;
    else if (r.status === 404) await db.from('device_tokens').delete().eq('token', token);
  }
  return Response.json({ sent });
});
