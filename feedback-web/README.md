# Free Static Feedback Web Form

This folder hosts the anonymous friend-feedback form for **Muhasabah Pools**.

## Deploy in 2 minutes (free)
- **GitHub Pages**: Push `feedback-web/index.html` to a repo (e.g. `se-feedback`), go to **Settings → Pages**, and deploy from `main`.
- **Cloudflare Pages / Netlify**: Drag-and-drop the `feedback-web/` folder.

## After deploying
1. Copy the live URL (e.g. `https://YOUR_USERNAME.github.io/se-feedback`).
2. Set `FEEDBACK_WEB_URL` in your Flutter `.env.json` to that URL.
3. Update `BACKEND_URL` in `index.html` if your Hugging Face Space URL ever changes.
4. Allow CORS from that origin in your Hugging Face FastAPI app.
