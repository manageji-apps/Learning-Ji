![Learning Ji logo](Learning-Ji-logo.png)

# Learning Ji

**Learning Management System (LMS)**

Delivers courses, lessons, assignments and tests online and tracks every learner's progress.

Learning Ji runs on **Android phones** and **Windows PCs**, keeps working **without internet**, and shares your organisation's data safely between everyone who uses it.

---

## Who is it for?

Everyone in your organisation gets a role, and sees only what that role needs.

| Role | What they can do |
|---|---|
| **Organisation Admin** | Everything: courses, lessons, enrolments, certificates, users and reports. |
| **Course Admin** | Enrols learners, assigns instructors, issues certificates. |
| **Instructor** | Creates courses, lessons, assignments and quizzes; grades work. |
| **Manager** | Progress reports (read only). |
| **Learner** | Enrols, learns lessons in order, submits assignments, takes quizzes, sees own progress and certificate. |

---

## What you can manage

Learning Ji has 9 main areas:

- **Courses**
- **Lessons**
- **Enrolments and progress**
- **Lessons done**
- **Assignments**
- **Submissions**
- **Quizzes**
- **Quiz results**
- **Announcements**

### Courses

**You record:** Title, Category, Description, Duration (hours), Instructor, Level, Complete within (days), Status.
- **Level:** Beginner / Intermediate / Advanced
- **Status:** Draft / Published / Archived
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** lessons, learners, assignments, quizzes, on the same screen.

### Lessons

**You record:** Course, Module, Lesson, Order, Text, Video / document link.
- **Linked to:** course, so you pick them from a list instead of retyping.

### Enrolments and progress

**You record:** Course, Learner name, Learner mobile (learner logs in with this), Start date, Complete by, Lessons done, Total lessons, Completion %, Last activity, Certificate number, Status.
- **Status:** Enrolled / In progress / Completed / Dropped
- **Linked to:** course, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** lessons done, submissions, quiz attempts, on the same screen.

### Lessons done

**You record:** Enrolment, Lesson, Done on.
- **Linked to:** enrolment, lesson, so you pick them from a list instead of retyping.

### Assignments

**You record:** Course, Title, Instructions, Due date, Maximum marks.
- **Linked to:** course, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** submissions, on the same screen.

### Submissions

**You record:** Assignment, Enrolment, Answer / link, Submitted on, Marks, Feedback, Status.
- **Status:** Submitted / Graded / Returned
- **Linked to:** assignment, enrolment, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.

### Quizzes

**You record:** Course, Quiz, Maximum marks, Pass marks, Attempts allowed, Due date, Quiz link (form / test).
- **Linked to:** course, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** attempts, on the same screen.

### Quiz results

**You record:** Quiz, Enrolment, Score, Taken on, Result, Attempt.
- **Linked to:** quiz, enrolment, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.

### Announcements

**You record:** Title, Course (empty = everyone), Message, Date.
- **Linked to:** course, so you pick them from a list instead of retyping.

### Highlights

Beyond simple record keeping, Learning Ji includes:

- Courses.
- Ordered lessons (links).
- Enrolment with complete-by date.
- Lessons done in order with completion % and certificate number.
- Assignments and grading.
- Quizzes with pass mark and attempt limit (score entered, no in-app test taking).
- Announcements.

---

## Alerts that tell you what needs attention

Rows are colour-coded, and an alerts screen lists everything that needs attention. It is worked out on your own device, so it works offline too.

- 🔴 **Light red**: Overdue / failed. Assignment overdue or course not completed in time.
- 🟠 **Orange**: Due soon. Assignment or course due within the alert period.
- 🟢 **Green**: On track. Progressing as planned.

---

## Dashboard, search and reports

- **Dashboard:** the figures that matter at a glance, items that need attention, and shortcuts to every area.
- **Search:** one search box across everything you are allowed to see.
- **6 ready-made reports:**

  - Course completion
  - Learner progress
  - Quiz results
  - Assignment submissions
  - Inactive learners
  - Certificates issued

  Choose a report and a period, view it on screen, or download it as **Excel, PDF or CSV**.

---

## Who can see and change what

*Edit* means the role can add and change records; *View* means read-only.

| Module | Organisation Admin | Course Admin | Instructor | Manager | Learner |
|---|---|---|---|---|---|
| Courses | Edit | Edit | Edit | View | View |
| Lessons | Edit | Edit | Edit | View | View |
| Enrolments and progress | Edit | Edit | View | View | View |
| Lessons done | Edit | Edit | View | View | Edit |
| Assignments | Edit | Edit | Edit | View | View |
| Submissions | Edit | Edit | Edit | View | Edit |
| Quizzes | Edit | Edit | Edit | View | View |
| Quiz results | Edit | Edit | Edit | View | View |
| Announcements | Edit | Edit | Edit | View | View |

People can be assigned to specific academies, and then see only the records of the academies they belong to. This is checked on the device **and again** in the organisation's shared sheet, so hiding a screen is never the only protection.

---

## Works without internet

Every phone and PC keeps its own copy of your data. You can add and change records anywhere, with or without a connection. When the internet is available, the app shares changes with your organisation's **own Google Sheet**, which holds the shared copy. There is no other server and no subscription server to depend on.

If two people change the same record at the same time, the app shows both versions **side by side** and lets you choose which to keep. Nothing is overwritten silently.

---

## Signing in (no passwords to remember)

1. **The administrator sets up the organisation once.** Choose *I am the admin*, enter your mobile number, name and organisation name, and connect the organisation's own Google Sheet by pasting a small script (an in-app guide walks you through it, with a *Copy script* button). The organisation is created and an **invite code** is shown.
2. **Each team member asks for access.** Choose *I am a user*, enter your mobile number, name and the invite code, and tap *Request access*.
3. **The administrator approves** the request under *Users & roles* and gives the person one or more roles.
4. From then on the app **opens straight in**. Each approved device keeps its own secret key; the shared sheet stores only a fingerprint of it.

The administrator can approve or reject requests, change roles, disable a person who has left, sign everyone out of every device, and recover the organisation on a new phone or PC with the admin key.

---

## Backup, history and your data

- **Password-protected backups:** create an encrypted backup of everything on your device, store it wherever you like, and check that it can be restored.
- **Change history:** an audit log records who changed what, and when.
- **Your own logo and organisation name:** the administrator can set them in the app.
- **Your data is yours:** it lives on your devices and in your own Google Sheet.

---

## Where things stand today

The **Android app** and the **Windows app** are both built (27 Nov 2026) and have passed our automated checks of the screens, forms, reports and business rules, and of the permission rules in the shared sheet.

**What this means for you**

- The Android app is a ready-to-install file and the Windows app is a ready-to-run folder. Neither is in the Google Play Store or the Microsoft Store yet.
- We have not yet tried them on real devices in the field. If you would like to pilot it with your team, contact us.

**Not included yet**

- Video hosting
- In-app quiz engine
- Discussion replies

---

## Frequently asked questions

**Do we need internet to use Learning Ji?**  
No. Everything works offline. Internet is only needed to share changes between devices.

**Where is our data stored?**  
On each device, and in a Google Sheet that belongs to your organisation. We do not keep your data on our servers.

**Can several people use it at once?**  
Yes. Each person is approved by the administrator and given a role. Changes are shared when devices connect.

**What if someone leaves the organisation?**  
The administrator disables the account, and can sign that person out of every device.

**We have more than one academy. Can each see its own records?**  
Yes. Assign people to a academy and they see only that academy's records.

**Can I take my data out?**  
Yes. Every report can be downloaded as Excel, PDF or CSV, and encrypted backups can be created at any time.

**Is there an iPhone version?**  
Not yet. Today there are Android and Windows apps.
