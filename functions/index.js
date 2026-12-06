const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");
const nodemailer = require("nodemailer");
const crypto = require("crypto");

admin.initializeApp({ databaseURL: "https://ryan-taxi-default-rtdb.europe-west1.firebasedatabase.app" });
const db = admin.firestore();

const SMTP_HOST = defineSecret("SMTP_HOST");
const SMTP_PORT = defineSecret("SMTP_PORT");
const SMTP_USER = defineSecret("SMTP_USER");
const SMTP_PASS = defineSecret("SMTP_PASS");
const SMTP_FROM = defineSecret("SMTP_FROM");

const ADMIN_UID = "hXMwa0PlTSZ5Bea29qacQHRBdMc2";
const REGION = "europe-west1";
const PASSWORD_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#$%";

function clean(value, maxLength = 120) {
  return typeof value === "string" ? value.trim().slice(0, maxLength) : "";
}

function makePassword() {
  let value = "";
  for (let i = 0; i < 16; i++) {
    value += PASSWORD_CHARS[crypto.randomInt(0, PASSWORD_CHARS.length)];
  }
  return value;
}

// Only a SHA-256 fingerprint is stored. The actual password is never saved.
async function reserveUniquePassword(uid) {
  for (let attempt = 0; attempt < 12; attempt++) {
    const password = makePassword();
    const fingerprint = crypto.createHash("sha256").update(password).digest("hex");
    const ref = db.collection("driverPasswordFingerprints").doc(fingerprint);
    try {
      await db.runTransaction(async (tx) => {
        const existing = await tx.get(ref);
        if (existing.exists) throw new Error("PASSWORD_COLLISION");
        tx.create(ref, {
          driverUid: uid,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      });
      return { password, fingerprint };
    } catch (error) {
      if (error.message !== "PASSWORD_COLLISION") throw error;
    }
  }
  throw new HttpsError("internal", "Password gaar ah lama abuuri karin. Mar kale isku day.");
}

function mailTransport() {
  const host = SMTP_HOST.value();
  const port = Number(SMTP_PORT.value());
  const user = SMTP_USER.value();
  const pass = SMTP_PASS.value();
  if (!host || !port || !user || !pass) {
    throw new HttpsError("failed-precondition", "Adeegga email-ka wali lama habayn.");
  }
  return nodemailer.createTransport({
    host,
    port,
    secure: port === 465,
    auth: { user, pass },
  });
}

function escapeHtml(value) {
  return value.replace(/[&<>"']/g, (char) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  })[char]);
}

async function sendDriverPassword(email, name, password) {
  const transport = mailTransport();
  const from = SMTP_FROM.value() || SMTP_USER.value();
  await transport.sendMail({
    from: `RYAN TAXI <${from}>`,
    to: email,
    subject: "RYAN TAXI - Password-ka akoonkaaga darawal",
    text:
      `Salaan ${name},\n\n` +
      "Codsigaaga RYAN TAXI waa la helay. Password-kaaga gaarka ah waa:\n\n" +
      `${password}\n\n` +
      "Ku gal app-ka adigoo adeegsanaya Gmail-kaaga iyo password-kan. " +
      "Ha la wadaagin qof kale. Maamulka ayaa wali ansixinaya codsigaaga.\n\n" +
      "RYAN TAXI",
    html:
      `<p>Salaan ${escapeHtml(name)},</p>` +
      "<p>Codsigaaga RYAN TAXI waa la helay. Password-kaaga gaarka ah waa:</p>" +
      `<p style="font-size:22px;font-weight:bold;letter-spacing:2px">${escapeHtml(password)}</p>` +
      "<p>Ku gal app-ka adigoo adeegsanaya Gmail-kaaga iyo password-kan. " +
      "Ha la wadaagin qof kale. Maamulka ayaa wali ansixinaya codsigaaga.</p>" +
      "<p>RYAN TAXI</p>",
  });
}

exports.registerDriver = onCall(
  { region: REGION, secrets: [SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS, SMTP_FROM] },
  async (request) => {
    const name = clean(request.data?.name);
    const email = clean(request.data?.email, 254).toLowerCase();
    const phone = clean(request.data?.phone, 20);
    const vehicle = clean(request.data?.vehicle);
    const plate = clean(request.data?.plate, 30);

    if (!name || !email || !phone || !vehicle || !plate) {
      throw new HttpsError("invalid-argument", "Dhammaan xogta darawalka waa in la buuxiyaa.");
    }
    if (!/^[A-Z0-9._%+-]+@gmail\.com$/i.test(email)) {
      throw new HttpsError("invalid-argument", "Fadlan isticmaal Gmail sax ah.");
    }
    if (!/^\+?[0-9]{8,15}$/.test(phone)) {
      throw new HttpsError("invalid-argument", "Telefoon sax ah geli.");
    }

    let userRecord;
    let fingerprint;
    try {
      userRecord = await admin.auth().createUser({
        email,
        password: makePassword(),
        displayName: name,
        disabled: false,
      });

      const reserved = await reserveUniquePassword(userRecord.uid);
      fingerprint = reserved.fingerprint;
      await admin.auth().updateUser(userRecord.uid, { password: reserved.password });

      await db.collection("drivers").doc(userRecord.uid).set({
        uid: userRecord.uid,
        name,
        email,
        phone,
        vehicle,
        plate,
        status: "pending",
        online: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      await sendDriverPassword(email, name, reserved.password);
      return { ok: true };
    } catch (error) {
      if (userRecord) {
        await db.collection("drivers").doc(userRecord.uid).delete().catch(() => {});
        await admin.auth().deleteUser(userRecord.uid).catch(() => {});
      }
      if (fingerprint) {
        await db.collection("driverPasswordFingerprints").doc(fingerprint).delete().catch(() => {});
      }
      if (error instanceof HttpsError) throw error;
      if (error.code === "auth/email-already-exists") {
        throw new HttpsError("already-exists", "Gmail-kan horay ayuu uga diiwaangashan yahay RYAN TAXI.");
      }
      console.error("registerDriver failed:", error.message);
      throw new HttpsError("internal", "Diiwaangelinta ama dirista email-ku way fashilantay. Hubi Gmail-ka ama mar kale isku day.");
    }
  }
);

exports.resetDriverPassword = onCall(
  { region: REGION, secrets: [SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS, SMTP_FROM] },
  async (request) => {
    if (!request.auth || request.auth.uid !== ADMIN_UID) {
      throw new HttpsError("permission-denied", "Kaliya maamulka RYAN TAXI ayaa password beddeli kara.");
    }
    const driverId = clean(request.data?.driverId, 128);
    if (!driverId) throw new HttpsError("invalid-argument", "Darawal sax ah dooro.");

    const driverRef = db.collection("drivers").doc(driverId);
    const driverSnap = await driverRef.get();
    if (!driverSnap.exists) throw new HttpsError("not-found", "Darawalka lama helin.");

    const driver = driverSnap.data();
    const email = clean(driver.email, 254).toLowerCase();
    const name = clean(driver.name) || "Darawal";
    if (!email) throw new HttpsError("failed-precondition", "Gmail-ka darawalka lama hayo.");

    let reserved;
    try {
      reserved = await reserveUniquePassword(driverId);
      await admin.auth().updateUser(driverId, { password: reserved.password, disabled: false });
      await sendDriverPassword(email, name, reserved.password);
      return { ok: true };
    } catch (error) {
      // If email delivery fails, disable the account so an unseen password cannot be used.
      await admin.auth().updateUser(driverId, { disabled: true }).catch(() => {});
      console.error("resetDriverPassword failed:", error.message);
      throw new HttpsError("internal", "Password-ka lama diri karin. Akoonka si ku-meel-gaar ah ayaa loo xannibay; maamulka ha isku dayo mar kale.");
    }
  }
);


// Push a high-priority audible dispatch alert to the assigned driver.
exports.notifyDriverOfNewTrip = onDocumentCreated(
  { document: "trips/{tripId}", region: REGION },
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;

    const trip = snapshot.data();
    if (trip.status !== "requested") return;

    const driverId = clean(trip.driverId, 128);
    const tripId = clean(event.params.tripId, 128);
    if (!driverId || !tripId) return;

    const tokenRef = db.collection("driverPushTokens").doc(driverId);
    const tokenSnapshot = await tokenRef.get();
    const token = clean(tokenSnapshot.data()?.token, 4096);
    if (!token) {
      console.log("No registered push token for assigned driver:", driverId);
      return;
    }

    const passengerName = clean(trip.passengerName, 80) || "Rakaab cusub";
    try {
      const messageId = await admin.messaging().send({
        token,
        notification: {
          title: "DALAB CUSUB • RYAN TAXI",
          body: passengerName + " ayaa kuu soo diray dalab cusub. Fur app-ka si aad uga jawaabto.",
        },
        data: {
          type: "trip_request",
          tripId,
          driverId,
        },
        android: {
          priority: "high",
          ttl: 60 * 1000,
          notification: {
            channelId: "ryan_trip_requests_v3",
            sound: "default",
            priority: "max",
            defaultVibrateTimings: true,
            visibility: "public",
          },
        },
      });
      console.log("Trip request push sent:", tripId, messageId);
    } catch (error) {
      if ([
        "messaging/invalid-registration-token",
        "messaging/registration-token-not-registered",
      ].includes(error.code)) {
        await tokenRef.delete().catch(() => {});
      }
      console.error("Trip request push failed:", tripId, error.code || error.message);
    }
  }
);

exports.recordTripCommission = onDocumentUpdated(
  { document: "trips/{tripId}", region: REGION },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    const tripId = event.params.tripId;
    if (!before || !after || before.status === "completed" || after.status !== "completed") return;
    const driverId = clean(after.driverId, 128);
    if (!driverId) return;

    const tripRef = db.collection("trips").doc(tripId);
    const driverRef = db.collection("drivers").doc(driverId);
    const commissionRef = db.collection("driverCommissions").doc(tripId);
    const settingsRef = db.collection("settings").doc("app");

    await db.runTransaction(async (tx) => {
      const [tripSnap, driverSnap, commissionSnap, settingsSnap] = await Promise.all([
        tx.get(tripRef), tx.get(driverRef), tx.get(commissionRef), tx.get(settingsRef),
      ]);
      if (!tripSnap.exists || !driverSnap.exists || commissionSnap.exists) return;
      const trip = tripSnap.data();
      if (trip.status !== "completed" || trip.driverId !== driverId) return;

      const settings = settingsSnap.exists ? settingsSnap.data() : {};
      const farePerKm = Number(settings.farePerKm) > 0 ? Number(settings.farePerKm) : 7000;
      const commissionPercent = Number(settings.commissionPercent) >= 0
        ? Number(settings.commissionPercent) : 10;
      const distanceMeters = Math.max(0, Number(trip.distanceMeters) || 0);
      const verifiedFare = Number(((distanceMeters / 1000) * farePerKm).toFixed(2));
      const commissionAmount = Number((verifiedFare * commissionPercent / 100).toFixed(2));

      const driver = driverSnap.data();
      const newCount = Math.max(0, Number(driver.commissionBatchCount) || 0) + 1;
      const newTotal = Number(((Number(driver.commissionPendingTotal) || 0) + commissionAmount).toFixed(2));
      const hold = newCount >= 50;

      tx.update(tripRef, {
        fareSLSH: verifiedFare,
        commissionPercent,
        commissionSLSH: commissionAmount,
        commissionRecordedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      tx.create(commissionRef, {
        tripId, driverId, fareSLSH: verifiedFare, commissionPercent,
        commissionSLSH: commissionAmount, status: "pending",
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      tx.update(driverRef, {
        commissionBatchCount: newCount,
        commissionPendingTotal: newTotal,
        commissionHold: hold,
        commissionHoldAt: hold ? admin.firestore.FieldValue.serverTimestamp() : null,
      });
    });
  }
);


// Server-authoritative 15-second dispatch expiry.
// Cloud Tasks continues dispatch even when the driver's app is backgrounded or closed.
const { getFunctions } = require("firebase-admin/functions");
const { onTaskDispatched } = require("firebase-functions/v2/tasks");

const DISPATCH_RESPONSE_MS = 15 * 1000;
const ONLINE_LOCATION_MAX_AGE_MS = 120 * 1000;

function distanceMeters(lat1, lon1, lat2, lon2) {
  const radians = (degrees) => degrees * Math.PI / 180;
  const dLat = radians(lat2 - lat1);
  const dLon = radians(lon2 - lon1);
  const a = Math.sin(dLat / 2) ** 2 +
    Math.cos(radians(lat1)) * Math.cos(radians(lat2)) *
    Math.sin(dLon / 2) ** 2;
  return 6371000 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

async function enqueueTripExpiry(tripId, trip, delaySeconds = 15) {
  if (!trip || trip.status !== "requested") return;
  const assignedDriverId = clean(trip.driverId, 128);
  const assignedAt = trip.forwardedAt?.toMillis
    ? trip.forwardedAt.toMillis()
    : trip.requestedAt?.toMillis
      ? trip.requestedAt.toMillis()
      : 0;
  if (!assignedDriverId || !assignedAt) {
    console.warn("Cannot schedule trip expiry; assignment timestamp missing:", tripId);
    return;
  }
  await getFunctions(undefined, REGION).taskQueue("expireTripRequest").enqueue({
    tripId,
    assignedDriverId,
    assignedAt,
  }, {
    scheduleDelaySeconds: Math.max(1, Math.min(3600, delaySeconds)),
    dispatchDeadlineSeconds: 60,
  });
}

async function retryTripExpiry(tripId, assignedDriverId, assignedAt, delaySeconds = 15) {
  await getFunctions(undefined, REGION).taskQueue("expireTripRequest").enqueue({
    tripId,
    assignedDriverId,
    assignedAt,
  }, {
    scheduleDelaySeconds: Math.max(1, Math.min(3600, delaySeconds)),
    dispatchDeadlineSeconds: 60,
  });
  console.log("Trip dispatch retry scheduled:", tripId, "delay:", delaySeconds);
}

exports.scheduleInitialTripExpiry = onDocumentCreated(
  { document: "trips/{tripId}", region: REGION, retry: true },
  async (event) => {
    const trip = event.data?.data();
    if (!trip || trip.status !== "requested") return;
    await enqueueTripExpiry(event.params.tripId, trip);
  }
);

exports.scheduleForwardedTripExpiry = onDocumentUpdated(
  { document: "trips/{tripId}", region: REGION, retry: true },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after || after.status !== "requested") return;
    if (before.driverId === after.driverId &&
        before.forwardedAt?.toMillis?.() === after.forwardedAt?.toMillis?.()) return;
    await enqueueTripExpiry(event.params.tripId, after);
  }
);

exports.expireTripRequest = onTaskDispatched(
  {
    region: REGION,
    retryConfig: { maxAttempts: 5, minBackoffSeconds: 5, maxBackoffSeconds: 30 },
    rateLimits: { maxConcurrentDispatches: 30 },
  },
  async (request) => {
    const tripId = clean(request.data?.tripId, 128);
    const expectedDriverId = clean(request.data?.assignedDriverId, 128);
    const assignedAt = Number(request.data?.assignedAt);
    if (!tripId || !expectedDriverId || !Number.isFinite(assignedAt)) {
      console.error("Invalid trip expiry task payload.");
      return;
    }

    const tripRef = db.collection("trips").doc(tripId);
    const tripSnapshot = await tripRef.get();
    if (!tripSnapshot.exists) return;
    const initialTrip = tripSnapshot.data();
    if (initialTrip.status !== "requested" ||
        initialTrip.driverId !== expectedDriverId) return;

    const currentAssignedAt = initialTrip.forwardedAt?.toMillis
      ? initialTrip.forwardedAt.toMillis()
      : initialTrip.requestedAt?.toMillis
        ? initialTrip.requestedAt.toMillis()
        : 0;
    if (currentAssignedAt !== assignedAt) return;

    const remaining = assignedAt + DISPATCH_RESPONSE_MS - Date.now();
    if (remaining > 0) {
      await retryTripExpiry(
        tripId, expectedDriverId, assignedAt, Math.ceil(remaining / 1000),
      );
      return;
    }

    const vehicleType = clean(initialTrip.vehicleType, 20);
    const cityId = clean(initialTrip.cityId, 128);
    const pickupLat = Number(initialTrip.pickupLatitude);
    const pickupLng = Number(initialTrip.pickupLongitude);
    if (!["taxi", "bajaj"].includes(vehicleType) ||
        !cityId || !Number.isFinite(pickupLat) || !Number.isFinite(pickupLng)) {
      console.error("Trip has invalid dispatch fields:", tripId);
      return;
    }

    const forwardedIds = Array.isArray(initialTrip.forwardedDriverIds)
      ? initialTrip.forwardedDriverIds.map(String)
      : [];
    const excluded = new Set([...forwardedIds, expectedDriverId]);
    const onlineSnapshot = await admin.database().ref("onlineDrivers").get();
    const online = onlineSnapshot.val();
    const now = Date.now();
    const candidates = [];

    if (online && typeof online === "object") {
      for (const [candidateId, candidate] of Object.entries(online)) {
        if (excluded.has(candidateId) || !candidate || typeof candidate !== "object") continue;
        if (candidate.vehicleType !== vehicleType || candidate.cityId !== cityId) continue;
        const lat = Number(candidate.latitude);
        const lng = Number(candidate.longitude);
        const updatedAt = Number(candidate.updatedAt);
        if (!Number.isFinite(lat) || !Number.isFinite(lng) ||
            !Number.isFinite(updatedAt) || now - updatedAt > ONLINE_LOCATION_MAX_AGE_MS ||
            now < updatedAt - 30000) continue;
        candidates.push({
          driverId: candidateId,
          distance: distanceMeters(pickupLat, pickupLng, lat, lng),
        });
      }
    }

    candidates.sort((a, b) => a.distance - b.distance);

    // RTDB presence can be stale. Check each nearest candidate against the
    // authoritative Firestore driver profile and continue to the next one
    // instead of abandoning dispatch when the closest candidate is invalid.
    let nextDriverId = null;
    let nextDriverToken = null;
    for (const candidate of candidates) {
      const candidateSnapshot = await db.collection("drivers").doc(candidate.driverId).get();
      if (!candidateSnapshot.exists) continue;
      const driver = candidateSnapshot.data();
      if (driver.status !== "approved" || driver.online !== true ||
          driver.cityId !== cityId || driver.vehicleType !== vehicleType) continue;

      // Do not assign a background request to a driver who cannot receive
      // its push alert; keep looking for the next eligible nearby driver.
      const candidateTokenSnapshot = await db.collection("driverPushTokens")
        .doc(candidate.driverId).get();
      const candidateToken = clean(candidateTokenSnapshot.data()?.token, 4096);
      if (!candidateToken) continue;

      nextDriverId = candidate.driverId;
      nextDriverToken = candidateToken;
      break;
    }

    if (!nextDriverId || !nextDriverToken) {
      await retryTripExpiry(tripId, expectedDriverId, assignedAt);
      return;
    }
    const forwarded = await db.runTransaction(async (tx) => {
      const latest = await tx.get(tripRef);
      if (!latest.exists) return false;
      const trip = latest.data();
      const latestAssignedAt = trip.forwardedAt?.toMillis
        ? trip.forwardedAt.toMillis()
        : trip.requestedAt?.toMillis
          ? trip.requestedAt.toMillis()
          : 0;
      if (trip.status !== "requested" || trip.driverId !== expectedDriverId ||
          latestAssignedAt !== assignedAt) return false;
      const latestForwarded = Array.isArray(trip.forwardedDriverIds)
        ? trip.forwardedDriverIds.map(String)
        : [];
      if (latestForwarded.includes(nextDriverId)) return false;
      tx.update(tripRef, {
        driverId: nextDriverId,
        driverName: "",
        driverPhone: "",
        driverVehicle: "",
        driverPlate: "",
        forwardedDriverIds: admin.firestore.FieldValue.arrayUnion(expectedDriverId),
        forwardedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return true;
    });

    if (!forwarded) return;
    try {
        await admin.messaging().send({
          token: nextDriverToken,
          notification: {
            title: "DALAB CUSUB • RYAN TAXI",
            body: "Dalab cusub ayaa laguu soo gudbiyey. Fur app-ka oo ka jawaab 15 ilbiriqsi gudahood.",
          },
          data: { type: "trip_request", tripId, driverId: nextDriverId },
          android: {
            priority: "high",
            ttl: 60 * 1000,
            notification: {
              channelId: "ryan_trip_requests_v3",
              sound: "default",
              priority: "max",
              defaultVibrateTimings: true,
              visibility: "public",
            },
          },
        });
      } catch (error) {
        if (["messaging/invalid-registration-token",
             "messaging/registration-token-not-registered"].includes(error.code)) {
          await db.collection("driverPushTokens").doc(nextDriverId).delete().catch(() => {});
        }
        console.error("Forwarded trip push failed:", tripId, error.code || error.message);
        throw error;
      }

    console.log("Expired trip automatically forwarded:", {
      tripId, fromDriver: expectedDriverId, toDriver: nextDriverId,
    });
  }
);
