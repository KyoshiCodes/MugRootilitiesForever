# MRF Music • 0.12.0

Keep this folder outside WoW. On Windows with Python 3 installed, double-click **Start MRF Music.cmd**. On other systems run `python3 server.py`. The launcher opens http://127.0.0.1:18746/ in your browser. Keep its console open while using the library. Close the tab to stop playback and press Ctrl+C in the console to stop the local server.

Paste an HTTPS video or playlist link, give it an optional title, choose **Load & save**, then press play. A watch link saves a single video even if it includes a list. Use a /playlist?list= link for an entire playlist. Use the YouTube controls within a playlist. Previous and Next switch between library entries. The up arrow changes library order. If an upload disallows embedding, use **Open on YouTube**.

In MRF 0.12.0, use **/mrf music** to save a character bookmark. Click a saved title and press Ctrl+C, then paste here. Copy link in the browser sends the link in the opposite direction through your clipboard. No automated transfer or game file access. The browser saves up to 50 entries locally, shared by users of that browser profile. Loading a video or playlist contacts [YouTube's privacy-enhanced player](https://support.google.com/youtube/answer/171780?hl=en). Availability depends on YouTube and your browser. This tool does not extract audio.

Press **M** to toggle Mini player and resize the window to suit your desktop. The same video stays mounted. **[** and **]** switch library entries, **S** stops playback and **/** opens the link field. These shortcuts work with the browser page focused. They are inactive in text fields, inside the embedded YouTube player and in WoW. The player does not stay on top automatically.

For the optional offline UI test, start the server and run `node _Reserve/test_music.cjs` from the repository with Playwright and Edge available. External page requests are blocked during this test.
