# Editorial sources

The catalogue contains names, search aliases and links. Its six categories share one data file between Flutter's offline directory and the gateway startup seed. Changes made by an administrator reach connected clients through the API.

| Candidate | Scope | Initial state |
| --- | --- | --- |
| E-Passport regional availability | The official onboarding form asks where the applicant is applying from. The bilingual guide covers the Bangladesh district and police-station selection. | Pending review in the Steps section. |
| E-Passport mobile application tutorial | Bangladesh’s High Commission in Singapore links to the video on its application instructions page. YouTube oEmbed identifies the uploader as **My Passport**. The submission carries the independent-channel classification. | Pending channel, language, relevance and playback review. |

The passport seed omits fees, document requirements and time estimates. Confirm the source in a browser before approving. Mission-specific procedures apply to their stated jurisdictions. A mission linking to a video establishes provenance for the link alone.

- [Bangladesh E-Passport onboarding](https://epassport.gov.bd/onboarding)
- [Bangladesh High Commission in Singapore tutorial reference](https://singapore.mofa.gov.bd/pages/static-pages/6952667c35ce18e1c05a979b)
- [Candidate video on YouTube](https://www.youtube.com/watch?v=e0H5NGlj-Aw)

## Monitoring and publication

Register an HTTPS government URL with its service, authority and retrieval method. Start the monitor or import text manually with its page or section locator and publication date. The monitor respects robots rules, uses bounded downloads and queues text changes with a content hash. It follows up to three redirects, such as http to https or a `www` prefix, but only while every hop stays on an HTTPS `.gov.bd` host whose robots.txt allows the page. A redirect anywhere else marks the source as blocked. An unchanged snapshot does not create another revision. Inspect page boundaries, headings, conditions and table cells in the console. Supply a reviewed translation for each language before approving.

The monitor runs once a day. After a failed run it retries in 5 minutes and doubles the wait each time, up to 6 hours, because every run crawls every source. A YouTube API error, such as an exhausted quota, skips that video check and leaves availability unchanged. It does not repeat the run.

Approval atomically supersedes the previous version of that source section. Unapproved snapshots cannot enter RAG. A guide stays public for 90 days after its last review, and a video for 90 days after its last playback check. Set `REVIEW_WINDOW_DAYS` (1 to 365) to change that. An item that lapses disappears from the app and the assistant stops citing it.

The console's **Expiring soon** tab lists everything that has lapsed or lapses within 14 days. A reviewer renews an item there after checking the official source again. Nothing is reimported and the published text does not change. The monitor never renews content, because an unchanged page does not show that a person has read it again. Approvals made together lapse together, so spread large batches out.

Video approval requires a playback check. Scheduled YouTube Data API checks suppress unavailable videos, but they do not extend the window, so reconfirm videos in the console too. Candidate and expired records remain in editorial history.

## Content pack, captured 1 December 2026

| Service | Official source | Scope |
| --- | --- | --- |
| NID | services.nidw.gov.bd FAQ | Updating information, correction documents, new registration |
| Birth registration | bcgdubai.gov.bd | Applications through the Dubai consulate only, labelled in every section |
| Driving licence | bsp.brta.gov.bd | Portal services and account registration |
| Tax | etaxnbr.gov.bd | First page choices only |
| Land | mutation.land.gov.bd | Definition, processing times, starting an application |

English text is a summary translated from Bangla where the source is Bangla, and Bangla text is translated where the source is English. The project owner approved publication to the local database. No person has checked the translations line by line. Videos are independent tutorials verified to exist through YouTube oEmbed. Their content and playback have not been watched.

Not captured: `epassport.gov.bd` and `bdris.gov.bd/br/application` refuse automated access, so passport and birth registration have no screenshots. `secure.incometax.gov.bd` disallows crawlers in robots.txt and was not used. Add screenshots by placing 618 x 1290 JPEG files in `assets/steps/` and describing them in `assets/walkthroughs.json`.
