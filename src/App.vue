<script setup>
import { computed, ref } from 'vue'
import { addDoc, collection, serverTimestamp } from 'firebase/firestore'
import { firestore, isFirebaseConfigured } from './firebase'

const ticketPrice = 3000
const guestCount = ref(2)
const name = ref('')
const email = ref('')
const phone = ref('')
const requestSent = ref(false)
const bookingId = ref('')
const isSubmitting = ref(false)
const errorMessage = ref('')

const total = computed(() => guestCount.value * ticketPrice)
const formattedTotal = computed(() => `LKR ${total.value.toLocaleString('en-LK')}`)

function updateGuests(amount) {
  guestCount.value = Math.min(10, Math.max(1, guestCount.value + amount))
}

function resetBooking() {
  requestSent.value = false
  bookingId.value = ''
  name.value = ''
  email.value = ''
  phone.value = ''
  guestCount.value = 2
  errorMessage.value = ''
}

async function submitRequest() {
  if (!isFirebaseConfigured) {
    errorMessage.value = 'Online ticket ordering is not available yet. Please call the hotel desk to order.'
    return
  }

  isSubmitting.value = true
  errorMessage.value = ''

  try {
    const cleanName = name.value.trim()
    const cleanEmail = email.value.trim().toLowerCase()
    const cleanPhone = phone.value.trim()

    const docRef = await addDoc(collection(firestore, 'ticket_bookings'), {
      customer_name: cleanName,
      email: cleanEmail,
      phone: cleanPhone,
      quantity: guestCount.value,
      ticket_price: ticketPrice,
      total_lkr: total.value,
      status: 'pending',
      created_at: serverTimestamp(),
    })

    bookingId.value = docRef.id
    requestSent.value = true

    // Send "Ticket order received" email automatically
    fetch('/api/confirm-email', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: docRef.id,
        customer_name: cleanName,
        email: cleanEmail,
        quantity: guestCount.value,
        total_lkr: total.value,
      }),
    }).catch((err) => console.error('Confirmation email failed:', err))
  } catch (error) {
    console.error('Ticket order submission failed', error)
    errorMessage.value = 'Your order could not be saved. Please try again or call the hotel desk.'
  } finally {
    isSubmitting.value = false
  }
}
</script>

<template>
  <div class="page-shell">
    <header class="site-header">
      <a class="brand" href="#" aria-label="Royal Mount Hotel home">
        <span class="brand-mark" aria-hidden="true">
          <svg viewBox="0 0 42 38" fill="none">
            <path d="M3 31 16 13l5 7 6-12 12 23H3Z" />
            <path d="m13 19 3 2 3-2m4-2 4 3 3-3M8 34h27" />
          </svg>
        </span>
        <span class="brand-name">Royal Mount <small>Hotel · Pussellawa</small></span>
      </a>
      <div class="event-kicker"><span></span> New Year's Eve · Pussellawa</div>
      <a class="header-link" href="#booking" @click="resetBooking">Buy tickets <span aria-hidden="true">↗</span></a>
    </header>

    <main>
      <div class="hero-banner">
        <h1 id="event-title">Welcome the <em>New Year</em> in style.</h1>
        <p class="intro">
          Gather for a night of great food, golden memories and music that keeps you dancing.
        </p>
      </div>

      <section class="event-layout" aria-labelledby="event-title">
        <div class="poster-panel">
          <img
            class="event-poster"
            src="/royal-mount-poster.png"
            alt="Royal Mount Hotel 31st Night Gala Dinner poster with fireworks and the hotel in Pussellawa"
          />
          <div class="poster-caption">
            <span class="live-dot" aria-hidden="true"></span>
            <span>One unforgettable night</span>
          </div>
        </div>

        <div class="booking-panel" id="booking">
          <div class="event-details">
            <div class="detail-item">
              <span class="detail-icon" aria-hidden="true">✦</span>
              <div><span class="detail-label">When</span><strong>31 December</strong></div>
            </div>
            <div class="detail-item">
              <span class="detail-icon" aria-hidden="true">◷</span>
              <div><span class="detail-label">Doors open</span><strong>8:00 PM onwards</strong></div>
            </div>
            <div class="detail-item">
              <span class="detail-icon" aria-hidden="true">♫</span>
              <div><span class="detail-label">The evening</span><strong>Gala dinner & DJ music</strong></div>
            </div>
          </div>

          <div class="price-line">
            <div>
              <span class="detail-label">Gala dinner ticket</span>
              <strong class="ticket-price">LKR 3,000 <span>/ person</span></strong>
            </div>
            <span class="price-flourish" aria-hidden="true">✳</span>
          </div>

          <form v-if="!requestSent" class="booking-form" @submit.prevent="submitRequest">
            <div class="form-heading">
              <div>
                <h2>Make it a night to remember</h2>
                <p>Choose your tickets. Our team will confirm payment with you.</p>
              </div>
              <div class="guest-stepper" aria-label="Number of tickets">
                <button
                  type="button"
                  aria-label="Remove one guest"
                  :disabled="guestCount <= 1"
                  @click="updateGuests(-1)"
                >−</button>
                <output aria-live="polite">{{ guestCount }}</output>
                <button
                  type="button"
                  aria-label="Add one guest"
                  :disabled="guestCount >= 10"
                  @click="updateGuests(1)"
                >+</button>
              </div>
            </div>

            <label class="field-label" for="guest-name">Your name</label>
            <input id="guest-name" v-model="name" autocomplete="name" placeholder="e.g. Alex Perera" required />

            <div class="field-row">
              <div>
                <label class="field-label" for="guest-email">Email address</label>
                <input id="guest-email" v-model="email" type="email" autocomplete="email" placeholder="you@example.com" required />
              </div>
              <div>
                <label class="field-label" for="guest-phone">Phone number</label>
                <input id="guest-phone" v-model="phone" type="tel" autocomplete="tel" placeholder="+94 77 123 4567" required />
              </div>
            </div>

            <div class="total-row">
              <span>{{ guestCount }} {{ guestCount === 1 ? 'ticket' : 'tickets' }} · LKR 3,000 each</span>
              <strong>{{ formattedTotal }}</strong>
            </div>

            <p v-if="errorMessage" class="form-error" role="alert">{{ errorMessage }}</p>
            <button class="submit-button" type="submit" :disabled="isSubmitting">
              {{ isSubmitting ? 'Submitting order…' : 'Purchase a ticket' }} <span aria-hidden="true">→</span>
            </button>
            <p class="form-note">Payment is confirmed manually by the hotel. Pay at hotel desk. No card is charged online.</p>
          </form>

          <div v-else class="confirmation" role="status">
            <span class="confirmation-icon" aria-hidden="true">✓</span>
            <div>
              <h2>Ticket order received</h2>
              <p>
                Thanks, {{ name }}. Your order for {{ guestCount }} {{ guestCount === 1 ? 'ticket' : 'tickets' }}
                is pending payment confirmation.
                <span v-if="bookingId"> Reference: <strong>{{ bookingId }}</strong>.</span>
                Our hotel team will be in touch.
              </p>
              <a href="tel:+94740335907">Questions? Call 074 033 5907 <span aria-hidden="true">↗</span></a>
              <button type="button" class="submit-button" style="margin-top: 14px;" @click="resetBooking">
                Buy more tickets <span aria-hidden="true">→</span>
              </button>
            </div>
          </div>

          <div class="contact-strip">
            <span>Questions? Call our hotel desk</span>
            <a href="tel:+94740335907">+94 74 033 5907</a>
          </div>
        </div>
      </section>

      <footer class="site-footer">
        <span>Royal Mount Hotel <span class="footer-dot">·</span> Pussellawa, Nuwara Eliya</span>
        <span>Celebrate well. Welcome the year beautifully.</span>
      </footer>
    </main>
  </div>
</template>