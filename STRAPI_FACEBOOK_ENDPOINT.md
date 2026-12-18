# Strapi Facebook Authentication Endpoint Setup

This guide shows how to create a custom Facebook authentication endpoint in your Strapi backend.

## Endpoint Details

**Route:** `POST /api/auth/facebook`

**Request Body:**

```json
{
  "facebook_id": "string",
  "email": "string",
  "username": "string",
  "name": "string",
  "picture": "string",
  "facebook_token": "string"
}
```

**Response (Success - 200):**

```json
{
  "jwt": "eyJhbGciOiJIUzI1NiIsInR5cCI...",
  "user": {
    "id": 1,
    "username": "user",
    "email": "user@example.com",
    "name": "User Name",
    "picture": "https://...",
    "phone": "0812345678",
    "p_no": "0812345678"
  }
}
```

**Response (Not Found - 404):**

```json
{
  "error": {
    "message": "User not found"
  }
}
```

---

## Implementation Steps

### Step 1: Create Custom Route

Create a file: `src/api/auth/routes/facebook.js`

```javascript
module.exports = {
  routes: [
    {
      method: "POST",
      path: "/auth/facebook",
      handler: "facebook.authenticate",
      config: {
        auth: false,
        policies: [],
      },
    },
  ],
};
```

### Step 2: Create Controller

Create a file: `src/api/auth/controllers/facebook.js`

```javascript
"use strict";

/**
 *  facebook controller
 */

const { createCoreController } = require("@strapi/strapi").factories;

module.exports = createCoreController("api::auth.auth", ({ strapi }) => ({
  async authenticate(ctx) {
    try {
      const { facebook_id, email, username, name, picture, facebook_token } =
        ctx.request.body;

      // Validate required fields
      if (!facebook_id || !email) {
        return ctx.badRequest("facebook_id and email are required");
      }

      // Check if user already exists (by email or facebook_id)
      const existingUser = await strapi.db
        .query("plugin::users-permissions.user")
        .findOne({
          where: {
            $or: [{ email: email }, { providers: { $contains: facebook_id } }],
          },
        });

      if (existingUser) {
        // User exists - return JWT
        const jwt = strapi.service("plugin::users-permissions.jwt").issue({
          id: existingUser.id,
        });

        return ctx.send({
          jwt,
          user: {
            id: existingUser.id,
            username: existingUser.username,
            email: existingUser.email,
            name: existingUser.name || "",
            picture: existingUser.picture || picture,
            phone: existingUser.phone || "",
            p_no: existingUser.p_no || "",
          },
        });
      } else {
        // User not found - return 404 so app knows to show registration
        return ctx.notFound("User not found. Please register to continue.");
      }
    } catch (err) {
      strapi.log.error("Facebook auth error:", err);
      return ctx.internalServerError("Authentication failed");
    }
  },
}));
```

### Step 3: Alternative - Create Service (Optional, for cleaner code)

Create a file: `src/api/auth/services/facebook.js`

```javascript
"use strict";

/**
 *  facebook service
 */

module.exports = () => ({
  async findOrCreateUser(facebookData) {
    const { facebook_id, email, username, name, picture } = facebookData;

    // Find existing user
    const user = await strapi.db
      .query("plugin::users-permissions.user")
      .findOne({
        where: {
          $or: [{ email: email }, { providers: { $contains: facebook_id } }],
        },
      });

    if (user) {
      // Update user's Facebook picture if available
      if (picture && picture !== user.picture) {
        await strapi.db.query("plugin::users-permissions.user").update({
          where: { id: user.id },
          data: { picture },
        });
      }
      return user;
    }

    // For new users, app will handle registration
    return null;
  },

  async generateJWT(user) {
    return strapi.service("plugin::users-permissions.jwt").issue({
      id: user.id,
    });
  },

  formatUserResponse(user, picture) {
    return {
      id: user.id,
      username: user.username,
      email: user.email,
      name: user.name || "",
      picture: user.picture || picture || "",
      phone: user.phone || "",
      p_no: user.p_no || "",
    };
  },
});
```

### Step 4: Update Controller (with Service)

```javascript
"use strict";

const { createCoreController } = require("@strapi/strapi").factories;

module.exports = createCoreController("api::auth.auth", ({ strapi }) => ({
  async authenticate(ctx) {
    try {
      const { facebook_id, email, username, name, picture, facebook_token } =
        ctx.request.body;

      // Validate
      if (!facebook_id || !email) {
        return ctx.badRequest("facebook_id and email are required");
      }

      // Use service to find user
      const user = await strapi.service("api::auth.facebook").findOrCreateUser({
        facebook_id,
        email,
        username,
        name,
        picture,
      });

      if (user) {
        // User found - generate JWT
        const jwt = await strapi
          .service("api::auth.facebook")
          .generateJWT(user);
        const formattedUser = strapi
          .service("api::auth.facebook")
          .formatUserResponse(user, picture);

        return ctx.send({
          jwt,
          user: formattedUser,
        });
      } else {
        // User not found - app will show registration form
        return ctx.notFound("User not found");
      }
    } catch (err) {
      strapi.log.error("Facebook auth error:", err);
      return ctx.internalServerError("Authentication failed");
    }
  },
}));
```

---

## Testing the Endpoint

### Using cURL:

```bash
curl -X POST http://localhost:1337/api/auth/facebook \
  -H "Content-Type: application/json" \
  -d '{
    "facebook_id": "123456789",
    "email": "user@example.com",
    "username": "user",
    "name": "User Name",
    "picture": "https://example.com/pic.jpg",
    "facebook_token": "abc123..."
  }'
```

### Using Postman:

1. Create a new POST request to `http://localhost:1337/api/auth/facebook`
2. Set header: `Content-Type: application/json`
3. Use the body from above
4. Send request

---

## File Structure

After implementing, your structure should look like:

```
src/api/auth/
├── controllers/
│   ├── facebook.js          (NEW - or add to existing)
│   └── auth.js
├── routes/
│   ├── facebook.js          (NEW - custom route)
│   └── auth.js
├── services/
│   ├── facebook.js          (NEW - optional)
│   └── auth.js
└── content-types/
    └── user/
        └── schema.json
```

---

## Notes

1. **Existing User Detection:**

   - Searches by email first (most common)
   - Also checks if facebook_id matches (if you store it as custom field)

2. **New User Registration:**

   - When user not found (404), Flutter app shows registration form
   - Pre-fills: email, username, name, picture
   - User provides: password, phone number
   - Standard registration endpoint handles the rest

3. **Picture Updates:**

   - If user exists but picture changed, endpoint updates it
   - Ensures profile pictures stay current

4. **JWT Generation:**
   - Uses Strapi's built-in JWT service
   - Token includes user ID
   - Returned to app for authenticated requests

---

## Troubleshooting

**405 Method Not Allowed:**

- Routes or controllers not properly registered
- Check file names and paths
- Restart Strapi server after changes: `npm run develop`

**404 Not Found:**

- Endpoint is working correctly (user doesn't exist)
- App will redirect to registration

**User not finding when they should:**

- Verify query is searching by both email and facebook_id
- Check database for user records
- Ensure email matching is case-insensitive if needed

---

## Integration with Flutter App

The Flutter app is already configured to:

1. Send Facebook data to this endpoint
2. If 200 (Success) - Auto-login and navigate to main page
3. If 404/401/405 (Not Found) - Show registration form with pre-filled data
4. User completes registration, then can login normally

No changes needed in Flutter!
