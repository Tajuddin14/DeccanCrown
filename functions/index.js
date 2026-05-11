const crypto = require("crypto");
const admin = require("firebase-admin");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const Twilio = require("twilio");

admin.initializeApp();

const otpSecrets = [
  "TWILIO_ACCOUNT_SID",
  "TWILIO_AUTH_TOKEN",
  "TWILIO_VERIFY_SERVICE_SID",
];
const CUSTOMER_SESSION_TTL_MS = 30 * 24 * 60 * 60 * 1000;

function getTwilioVerifyClient() {
  const accountSid = String(process.env.TWILIO_ACCOUNT_SID || "").trim();
  const authToken = String(process.env.TWILIO_AUTH_TOKEN || "").trim();
  const verifyServiceSid = String(
    process.env.TWILIO_VERIFY_SERVICE_SID || "",
  ).trim();

  if (!accountSid || !authToken || !verifyServiceSid) {
    throw new HttpsError(
      "failed-precondition",
      "Twilio Verify secrets are not configured on the backend.",
    );
  }

  return {
    client: Twilio(accountSid, authToken),
    verifyServiceSid,
  };
}

function normalizePhoneNumber(phoneNumber) {
  const value = String(phoneNumber || "").trim();
  if (!/^\+\d{10,15}$/.test(value)) {
    throw new HttpsError(
      "invalid-argument",
      "Phone number must be in E.164 format, for example +919876543210.",
    );
  }
  return value;
}

function userDocId(phoneNumber) {
  const digits = phoneNumber.replace(/\D/g, "");
  if (digits.length > 10 && digits.startsWith("91")) {
    return digits.slice(-10);
  }
  return digits;
}

async function upsertUserDocument(phoneNumber) {
  const db = admin.firestore();
  const docId = userDocId(phoneNumber);
  const userRef = db.collection("users").doc(docId);
  const snapshot = await userRef.get();
  const data = snapshot.data() || {};
  const isNewUser = !snapshot.exists;

  const batch = db.batch();
  batch.set(userRef, {
    phone: phoneNumber,
    phoneNumber,
    name: data.name || "",
    address: data.address || "",
    pinCode: data.pinCode || "",
    gmail: data.gmail || "",
    gender: data.gender || "Male",
    isUserRegistered: true,
    lastLoginAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    ...(isNewUser
      ? { createdAt: admin.firestore.FieldValue.serverTimestamp() }
      : {}),
  }, { merge: true });

  batch.set(userRef.collection("cart").doc("metadata"), {
    totalItems: 0,
    totalAmount: 0,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  batch.set(userRef.collection("favourites").doc("metadata"), {
    totalItems: 0,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  await batch.commit();
  return { isNewUser, docId };
}

function createCustomerSessionToken() {
  return crypto.randomBytes(32).toString("hex");
}

function hashCustomerSessionToken(token) {
  return crypto.createHash("sha256").update(String(token || "")).digest("hex");
}

function assertAdmin(request) {
  if (!request.auth?.token?.admin) {
    throw new HttpsError(
      "permission-denied",
      "Admin access is required for catalog management.",
    );
  }
}

function cleanString(value) {
  return String(value || "").trim();
}

function cleanStringList(value) {
  if (!Array.isArray(value)) {
    return [];
  }

  return value
    .map((item) => cleanString(item))
    .filter((item, index, items) => item && items.indexOf(item) === index);
}

function categoryDocId(value) {
  const cleaned = cleanString(value).toLowerCase();
  return cleaned
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");
}

function normalizeSortOrder(value, fallback = 999) {
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : fallback;
}

function buildCategoryPayload(data, { existingId = "" } = {}) {
  const title = cleanString(data?.title || data?.name);
  const requestedId = cleanString(data?.categoryId || data?.id);
  const categoryId = categoryDocId(requestedId || existingId || title);
  const collectionPath =
    cleanString(data?.collectionPath || data?.sourceCollection || data?.slug) ||
    title;
  const collectionPaths = [
    collectionPath,
    ...cleanStringList(data?.collectionPaths),
  ].filter((item, index, items) => item && items.indexOf(item) === index);

  if (!categoryId || !title || collectionPaths.length === 0) {
    throw new HttpsError(
      "invalid-argument",
      "categoryId, title, and at least one collection path are required.",
    );
  }

  return {
    categoryId,
    payload: {
      title,
      name: title,
      collectionPath: collectionPaths[0],
      collectionPaths,
      kicker: cleanString(data?.kicker || data?.tagline || data?.subtitle) ||
        "Featured picks",
      description: cleanString(data?.description || data?.details) ||
        "Freshly managed from your admin panel.",
      imageUrl: cleanString(data?.imageUrl || data?.image),
      sortOrder: normalizeSortOrder(data?.sortOrder || data?.priority),
      active: data?.active !== false,
      isSystem: data?.isSystem === true,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
  };
}

async function seedDefaultCategories() {
  const db = admin.firestore();
  const defaults = [
    {
      id: "beverages",
      title: "Beverages",
      collectionPaths: ["Beverages"],
      kicker: "Cold and refreshing",
      description: "Fresh coolers, shakes, and house drinks.",
      sortOrder: 10,
    },
    {
      id: "combos",
      title: "Combos",
      collectionPaths: ["Combos"],
      kicker: "Best value",
      description: "Curated meal bundles for quick ordering.",
      sortOrder: 20,
    },
    {
      id: "desserts",
      title: "Desserts",
      collectionPaths: ["Desserts"],
      kicker: "Sweet finish",
      description: "Creamy, rich, and ready to indulge.",
      sortOrder: 30,
    },
    {
      id: "todays-specials",
      title: "Todays Specials",
      collectionPaths: ["Todays Specials", "Today's Specials", "TodaySpecials"],
      kicker: "Chef curated",
      description: "Limited-time dishes worth trying today.",
      sortOrder: 40,
    },
    {
      id: "meals",
      title: "Meals",
      collectionPaths: ["Meals"],
      kicker: "Everyday comfort",
      description: "Full plates for lunch and dinner cravings.",
      sortOrder: 50,
    },
    {
      id: "starters",
      title: "Starters",
      collectionPaths: ["Starters"],
      kicker: "Snack first",
      description: "Light bites and crispy favourites.",
      sortOrder: 60,
    },
    {
      id: "breakfast",
      title: "Breakfast",
      collectionPaths: ["Breakfast"],
      kicker: "Morning picks",
      description: "Easy, warm, and fast breakfast options.",
      sortOrder: 70,
    },
  ];

  const batch = db.batch();
  for (const category of defaults) {
    const ref = db.collection("categories").doc(category.id);
    batch.set(ref, {
      title: category.title,
      name: category.title,
      collectionPath: category.collectionPaths[0],
      collectionPaths: category.collectionPaths,
      kicker: category.kicker,
      description: category.description,
      imageUrl: "",
      sortOrder: category.sortOrder,
      active: true,
      isSystem: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
  }

  await batch.commit();
  return defaults.length;
}

async function persistCustomerSession(docId) {
  const token = createCustomerSessionToken();
  const expiresAt = admin.firestore.Timestamp.fromDate(
    new Date(Date.now() + CUSTOMER_SESSION_TTL_MS),
  );

  await admin.firestore().collection("users").doc(docId).set({
    sessionHash: hashCustomerSessionToken(token),
    sessionExpiresAt: expiresAt,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  return {
    token,
    expiresAt: expiresAt.toMillis(),
  };
}

exports.sendCustomOtp = onCall({
  secrets: otpSecrets,
  invoker: "public",
}, async (request) => {
  const phoneNumber = normalizePhoneNumber(request.data?.phoneNumber);
  const { client, verifyServiceSid } = getTwilioVerifyClient();
  logger.info("sendCustomOtp request received", {
    phoneNumber,
    hasAuth: Boolean(request.auth),
  });

  try {
    const verification = await client.verify.v2
      .services(verifyServiceSid)
      .verifications.create({
        to: phoneNumber,
        channel: "sms",
      });

    return {
      success: true,
      phoneNumber,
      status: verification.status,
    };
  } catch (error) {
    logger.error("sendCustomOtp failed", {
      phoneNumber,
      code: error?.code,
      message: error?.message,
      moreInfo: error?.moreInfo,
      status: error?.status,
    });
    if (error?.code === 21608) {
      throw new HttpsError(
        "failed-precondition",
        "Twilio trial accounts can only send OTP to verified phone numbers. Verify this number in Twilio or upgrade the Twilio account.",
      );
    }
    throw new HttpsError(
      "internal",
      error?.message || "Failed to send OTP.",
    );
  }
});

exports.verifyCustomOtp = onCall({
  secrets: otpSecrets,
  invoker: "public",
}, async (request) => {
  const phoneNumber = normalizePhoneNumber(request.data?.phoneNumber);
  const code = String(request.data?.code || "").trim();
  logger.info("verifyCustomOtp request received", {
    phoneNumber,
    hasAuth: Boolean(request.auth),
    codeLength: code.length,
  });

  if (!/^\d{4,8}$/.test(code)) {
    throw new HttpsError("invalid-argument", "OTP code must be numeric.");
  }

  const { client, verifyServiceSid } = getTwilioVerifyClient();
  let check;
  try {
    check = await client.verify.v2
      .services(verifyServiceSid)
      .verificationChecks.create({
        to: phoneNumber,
        code,
      });
  } catch (error) {
    logger.error("verifyCustomOtp Twilio check failed", {
      phoneNumber,
      code: error?.code,
      message: error?.message,
      moreInfo: error?.moreInfo,
      status: error?.status,
    });
    throw new HttpsError(
      "internal",
      error?.message || "OTP verification failed on the provider.",
    );
  }

  logger.info("verifyCustomOtp Twilio check completed", {
    phoneNumber,
    status: check.status,
    valid: check.valid,
  });

  if (check.status !== "approved") {
    throw new HttpsError(
      "permission-denied",
      "OTP was incorrect or expired. Please request a new code and try again.",
    );
  }

  const { isNewUser, docId } = await upsertUserDocument(phoneNumber);
  const session = await persistCustomerSession(docId);
  return {
    verified: true,
    isNewUser,
    phoneNumber,
    sessionToken: session.token,
    sessionExpiresAt: session.expiresAt,
  };
});

exports.validateServiceArea = onCall({
  invoker: "public",
}, async (request) => {
  const city = String(request.data?.city || "").trim().toLowerCase();
  const state = String(request.data?.state || "").trim().toLowerCase();
  const country = String(request.data?.country || "").trim().toLowerCase();

  if (!city) {
    throw new HttpsError(
      "invalid-argument",
      "City is required for service area validation.",
    );
  }

  const normalizedCity = city.replace(/\s+/g, " ");
  const normalizedState = state.replace(/\s+/g, " ");
  const normalizedCountry = country.replace(/\s+/g, " ");

  const isGunturCity = normalizedCity === "guntur";
  const isAndhraPradesh =
    !normalizedState ||
    normalizedState === "andhra pradesh" ||
    normalizedState === "ap";
  const isIndia =
    !normalizedCountry ||
    normalizedCountry === "india" ||
    normalizedCountry === "in";

  const serviceable = isGunturCity && isAndhraPradesh && isIndia;

  return {
    serviceable,
    city: serviceable ? "Guntur" : request.data?.city || "",
    state: request.data?.state || "",
    message: serviceable
      ? "Delivering to Guntur"
      : "Sorry, our service is currently available only in Guntur.",
  };
});

exports.saveCategoryImage = onCall({}, async (request) => {
  assertAdmin(request);
  const categoryId = cleanString(request.data?.categoryId);
  const imageUrl = cleanString(request.data?.imageUrl);

  if (!categoryId || !imageUrl) {
    throw new HttpsError(
      "invalid-argument",
      "categoryId and imageUrl are required.",
    );
  }

  await admin.firestore().collection("categories").doc(categoryId).set({
    imageUrl,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  return { success: true, categoryId, imageUrl };
});

exports.saveCategory = onCall({}, async (request) => {
  assertAdmin(request);
  const existingId = cleanString(request.data?.existingCategoryId);
  const { categoryId, payload } = buildCategoryPayload(request.data, {
    existingId,
  });
  const ref = admin.firestore().collection("categories").doc(categoryId);

  await ref.set({
    ...payload,
    ...(existingId || cleanString(request.data?.categoryId)
      ? {}
      : { createdAt: admin.firestore.FieldValue.serverTimestamp() }),
  }, { merge: true });

  return { success: true, categoryId };
});

exports.deleteCategory = onCall({}, async (request) => {
  assertAdmin(request);
  const categoryId = cleanString(request.data?.categoryId);

  if (!categoryId) {
    throw new HttpsError("invalid-argument", "categoryId is required.");
  }

  await admin.firestore().collection("categories").doc(categoryId).set({
    active: false,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  return { success: true, categoryId };
});

exports.seedCatalogCategories = onCall({}, async (request) => {
  assertAdmin(request);
  const count = await seedDefaultCategories();
  return { success: true, seeded: count };
});

exports.saveHomeBanner = onCall({}, async (request) => {
  assertAdmin(request);
  const bannerId = cleanString(request.data?.bannerId) || undefined;
  const title = cleanString(request.data?.title);
  const subtitle = cleanString(request.data?.subtitle);
  const imageUrl = cleanString(request.data?.imageUrl);
  const videoUrl = cleanString(request.data?.videoUrl || request.data?.mediaUrl);
  const placement = cleanString(request.data?.placement) || "top";

  if (!title || (!imageUrl && !videoUrl)) {
    throw new HttpsError(
      "invalid-argument",
      "title and either imageUrl or videoUrl are required.",
    );
  }

  const ref = bannerId
    ? admin.firestore().collection("appBanners").doc(bannerId)
    : admin.firestore().collection("appBanners").doc();

  await ref.set({
    title,
    subtitle,
    imageUrl,
    videoUrl,
    placement,
    chip: cleanString(request.data?.chip) || "Featured",
    ctaLabel: cleanString(request.data?.ctaLabel) || "Explore",
    priority: Number(request.data?.priority || 99),
    active: request.data?.active !== false,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    ...(bannerId ? {} : { createdAt: admin.firestore.FieldValue.serverTimestamp() }),
  }, { merge: true });

  return { success: true, bannerId: ref.id };
});
