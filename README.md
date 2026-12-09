# Khan's Cars (Supabase version)

Two plain web pages, no build step:
- `index.html`: customer showroom (on sale, recently added, recently sold, enquiry form)
- `admin.html`: staff back office (sign-in required)

## Set up (about 10 minutes)
1. Create a project at supabase.com.
2. SQL Editor: paste all of `schema.sql` and run it once.
3. Authentication > Sign In / Providers: turn **off** "Allow new users to sign up". Then Authentication > Users > Add user, and create one login for each staff member. Anyone who can sign in is treated as staff.
4. Project Settings > API: copy the Project URL and the **anon public** key into `config.js`. Never use the service_role key.
5. Upload this whole folder to any static host (Netlify Drop, Cloudflare Pages, GitHub Pages, or your own server).
6. Open `admin.html`, sign in, go to Settings and enter your WhatsApp number and tax rate.

Customers only see the `public_cars` view, so purchase costs, repairs and sold prices are never exposed.
