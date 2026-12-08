// Edit an existing Google Drive file in place (same file id, same link: Drive keeps it as a new version).
//   { action: "meta", file_id }                 -> name, modifiedTime, canEdit
//   { action: "download", file_id }             -> { name, modifiedTime, base64 }
//   { action: "upload", file_id, base64, expect_modified? } -> new content as a new version of the same file;
//      with expect_modified it refuses when the file changed since it was read (someone edited it meanwhile).
// OAuth: GOOGLE_OAUTH_CLIENT_ID / _SECRET (or the Google Ads client) and GOOGLE_DRIVE_REFRESH_TOKEN (scope drive).
const CLIENT_ID = Deno.env.get('GOOGLE_OAUTH_CLIENT_ID') ?? Deno.env.get('GOOGLE_ADS_CLIENT_ID') ?? ''
const CLIENT_SECRET = Deno.env.get('GOOGLE_OAUTH_CLIENT_SECRET') ?? Deno.env.get('GOOGLE_ADS_CLIENT_SECRET') ?? ''
const REFRESH = Deno.env.get('GOOGLE_DRIVE_REFRESH_TOKEN') ?? ''
const json = (b: unknown, status = 200) => new Response(JSON.stringify(b), { status, headers: { 'Content-Type': 'application/json' } })

async function token(): Promise<string> {
  if (!CLIENT_ID || !CLIENT_SECRET || !REFRESH) throw new Error('nedostaju secrets: GOOGLE_DRIVE_REFRESH_TOKEN i OAuth client (GOOGLE_OAUTH_CLIENT_ID/SECRET ili GOOGLE_ADS_CLIENT_ID/SECRET)')
  const r = await fetch('https://oauth2.googleapis.com/token', { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ client_id: CLIENT_ID, client_secret: CLIENT_SECRET, refresh_token: REFRESH, grant_type: 'refresh_token' }) })
  const j = await r.json()
  if (!r.ok) throw new Error(`OAuth: ${j.error ?? r.status} ${j.error_description ?? ''}`)
  return j.access_token
}
const b64 = (u: Uint8Array) => { let s = ''; for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode(...u.subarray(i, i + 0x8000)); return btoa(s) }
const unb64 = (s: string) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0))

async function meta(at: string, id: string) {
  const r = await fetch(`https://www.googleapis.com/drive/v3/files/${id}?fields=name,mimeType,modifiedTime,capabilities/canEdit&supportsAllDrives=true`, { headers: { Authorization: `Bearer ${at}` } })
  const j = await r.json(); if (!r.ok) throw new Error(`Drive meta ${r.status}: ${j.error?.message ?? ''}`); return j
}

Deno.serve(async (req) => {
  try {
    const body = await req.json().catch(() => ({}))
    const id = String(body.file_id ?? '')
    if (!/^[\w-]{20,}$/.test(id)) return json({ error: 'file_id' }, 400)
    const at = await token()
    const m = await meta(at, id)
    if (body.action === 'meta') return json(m)
    if (body.action === 'download') {
      const r = await fetch(`https://www.googleapis.com/drive/v3/files/${id}?alt=media&supportsAllDrives=true`, { headers: { Authorization: `Bearer ${at}` } })
      if (!r.ok) throw new Error(`Drive download ${r.status}`)
      return json({ name: m.name, modifiedTime: m.modifiedTime, base64: b64(new Uint8Array(await r.arrayBuffer())) })
    }
    if (body.action === 'upload') {
      if (!m.capabilities?.canEdit) return json({ error: 'nalog nema pravo izmene ovog fajla', name: m.name }, 403)
      if (body.expect_modified && body.expect_modified !== m.modifiedTime) return json({ error: 'fajl je menjan posle preuzimanja', name: m.name, modifiedTime: m.modifiedTime }, 409)
      const r = await fetch(`https://www.googleapis.com/upload/drive/v3/files/${id}?uploadType=media&supportsAllDrives=true&fields=id,name,modifiedTime,version`, {
        method: 'PATCH', headers: { Authorization: `Bearer ${at}`, 'Content-Type': m.mimeType }, body: unb64(String(body.base64 ?? '')) })
      const j = await r.json(); if (!r.ok) throw new Error(`Drive upload ${r.status}: ${j.error?.message ?? ''}`)
      return json({ ok: true, ...j })
    }
    return json({ error: 'action' }, 400)
  } catch (e) {
    return json({ error: (e as Error).message }, 500)
  }
})
