# WhatsApp templates

Create these in **Meta Business Manager → WhatsApp → Message templates**, each in **Telugu (te)** and **English (en)**.
The name must be exactly `ssh_<key>`. `{{1}}`, `{{2}}`… are filled by the HMS in this order.
Until `WHATSAPP_TOKEN` and `WHATSAPP_PHONE_ID` are set in `.env`, messages are only printed in the server log.

| Template | Sent when | English body | Telugu body |
|---|---|---|---|
| `ssh_otp` (Authentication) | Patient portal login | Your Shivashankara Hospital login code is {{1}}. It expires in 5 minutes. | మీ శివశంకర హాస్పిటల్ లాగిన్ కోడ్ {{1}}. ఇది 5 నిమిషాల్లో ముగుస్తుంది. |
| `ssh_token_issued` | OPD registration | Hello {{1}}, your token number is {{2}} for {{3}}. Track your turn in the patient portal. | నమస్కారం {{1}}, {{3}} వద్ద మీ టోకెన్ నంబర్ {{2}}. పేషెంట్ పోర్టల్‌లో మీ వంతు చూడండి. |
| `ssh_your_turn` | Doctor calls the patient | {{1}}, token {{2}}: please go in to {{3}} now. | {{1}}, టోకెన్ {{2}}: దయచేసి ఇప్పుడు {{3}} గారి వద్దకు వెళ్ళండి. |
| `ssh_reports_ready` | Last test reported | {{1}}, all your reports are ready. Please return to {{2}} — you are back in the queue. | {{1}}, మీ రిపోర్టులన్నీ సిద్ధం. దయచేసి {{2}} గారి వద్దకు తిరిగి రండి — మీరు మళ్ళీ క్యూలో ఉన్నారు. |
| `ssh_appointment` | Website / portal booking | Appointment request {{1}} for {{2}} in {{3}} received. We will confirm shortly. | {{2}} న {{3}} విభాగంలో అపాయింట్‌మెంట్ అభ్యర్థన {{1}} అందింది. త్వరలో నిర్ధారిస్తాం. |
| `ssh_discharged` | Discharge / referral | {{1}} has been discharged. Please follow the advice in the discharge summary. | {{1}} డిశ్చార్జ్ అయ్యారు. డిశ్చార్జ్ సమ్మరీలోని సూచనలు పాటించండి. |
| `ssh_reminder` | Reminder with WhatsApp on | Reminder: {{1}}. {{2}} | గుర్తు: {{1}}. {{2}} |
| `ssh_follow_up` | Doctor sets a review date, or reception books the next visit | Hello {{1}}, your next visit at Shivashankara Hospital is booked for {{2}} with {{3}}. Please bring your previous prescription. | నమస్కారం {{1}}, శివశంకర హాస్పిటల్‌లో మీ తదుపరి సందర్శన {{2}} న {{3}} గారి వద్ద బుక్ అయింది. దయచేసి మీ పాత ప్రిస్క్రిప్షన్ తీసుకురండి. |
| `ssh_follow_up_reminder` | Day before the booked visit, after 9 am | Reminder {{1}}: your visit is tomorrow, {{2}}, with {{3}}. Reply or call the hospital to change it. | గుర్తు {{1}}: మీ సందర్శన రేపు, {{2}} న, {{3}} గారి వద్ద. మార్చాలంటే హాస్పిటల్‌కు కాల్ చేయండి. |

Staff always receive English; patients receive their chosen language (`patients.preferred_lang`).
