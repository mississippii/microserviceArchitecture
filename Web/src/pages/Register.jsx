import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { IdCard, Loader2, Store, UserRound, Wallet } from 'lucide-react'
import { api } from '../api'
import { useAuth } from '../auth'
import { ErrorMsg, Field, FormSection, LocateButton, Picker, localPhone } from '../ui'
import AuthLayout, { AuthSwitch } from './AuthLayout'

const WALLETS = [{ value: 'BKASH', label: 'bKash' }, { value: 'NAGAD', label: 'Nagad' }, { value: 'ROCKET', label: 'Rocket' }]

/** Create shop: the owner's account and the shop in one step (POST /api/sellers/register), then straight into the Seller Centre. */
export default function CreateShop() {
  const { login } = useAuth()
  const navigate = useNavigate()
  const [owner, setOwner] = useState({ ownerName: '', phone: '', email: '', password: '' })
  const [shop, setShop] = useState({
    shopName: '', address: '', upazila: '', district: '', lat: '', lng: '', nidNumber: '', tinNumber: '', tradeLicenceNumber: '', tradeLicenceExpiry: '',
    mobileBankingProvider: 'BKASH', mobileBankingNumber: '', bankName: '', bankAccountName: '', bankAccountNumber: '', bankBranch: '',
  })
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)
  const value = (e) => (e.target.type === 'tel' ? localPhone(e.target.value) : e.target.value)
  const o = (k) => (e) => setOwner({ ...owner, [k]: value(e) })
  const s = (k) => (e) => setShop({ ...shop, [k]: value(e) })
  const hasPayout = shop.mobileBankingNumber.trim() || shop.bankAccountNumber.trim()
  const hasBank = !!shop.bankAccountNumber.trim()

  const submit = async (e) => {
    e.preventDefault()
    setBusy(true)
    setError(null)
    try {
      await api('/api/sellers/register', {
        method: 'POST',
        body: {
          ...owner, email: owner.email.trim(),
          shop: {
            ...shop, lat: Number(shop.lat), lng: Number(shop.lng), deliveryRadiusM: 5000, // radius can be changed later in My shop
            nidNumber: shop.nidNumber.trim() || null, tinNumber: shop.tinNumber.trim() || null,
            tradeLicenceNumber: shop.tradeLicenceNumber.trim() || null, tradeLicenceExpiry: shop.tradeLicenceExpiry || null,
            mobileBankingProvider: shop.mobileBankingNumber.trim() ? shop.mobileBankingProvider : null,
          },
        },
      })
      await login(owner.phone, owner.password)
      navigate('/seller', { replace: true })
    } catch (err) {
      setError(err)
    } finally {
      setBusy(false)
    }
  }

  return (
    <AuthLayout title="Create shop" wide footer={<AuthSwitch label="Have a shop?" to="/login" text="Log in" />}>
      <form onSubmit={submit} className="divide-y divide-line [&>section]:py-4 [&>section:first-child]:pt-0">
        <FormSection icon={UserRound} title="Owner">
          <Field label="Owner name">
            <input className="input" name="name" autoComplete="name" required maxLength={100} value={owner.ownerName} onChange={o('ownerName')} />
          </Field>
          <div className="grid gap-3 sm:grid-cols-2">
            <Field label="Mobile">
              <input className="input num" name="phone" type="tel" autoComplete="tel-national" required inputMode="numeric" placeholder="01712345678"
                     pattern="01[3-9][0-9]{8}" title="Bangladeshi mobile number, e.g. 01712345678" value={owner.phone} onChange={o('phone')} />
            </Field>
            <Field label="Email">
              <input className="input" name="email" type="email" autoComplete="email" spellCheck={false} autoCapitalize="none" required maxLength={150}
                     value={owner.email} onChange={o('email')} />
            </Field>
          </div>
          <Field label="Password">
            <input className="input" name="new-password" type="password" required minLength={8} maxLength={72} placeholder="Min 8 characters" autoComplete="new-password"
                   value={owner.password} onChange={o('password')} />
          </Field>
        </FormSection>

        <FormSection icon={Store} title="Shop">
          <Field label="Shop name">
            <input className="input" name="organization" autoComplete="organization" required maxLength={150} value={shop.shopName} onChange={s('shopName')} />
          </Field>
          <Field label="Address">
            <input className="input" name="street-address" autoComplete="street-address" required maxLength={300} placeholder="Village, area or road" value={shop.address} onChange={s('address')} />
          </Field>
          <div className="grid grid-cols-2 gap-3">
            <Field label="Upazila">
              <input className="input" autoComplete="address-level3" required maxLength={100} value={shop.upazila} onChange={s('upazila')} />
            </Field>
            <Field label="District">
              <input className="input" autoComplete="address-level2" required maxLength={100} value={shop.district} onChange={s('district')} />
            </Field>
          </div>
          <fieldset className="space-y-2">
            <legend className="sr-only">Shop location</legend>
            <LocateButton className="btn-quiet w-full" onPick={({ lat, lng }) => setShop({ ...shop, lat, lng })} />
            <div className="grid grid-cols-2 gap-3">
              <Field label="Latitude">
                <input className="input num" autoComplete="off" type="number" inputMode="decimal" step="any" min="-90" max="90" required value={shop.lat} onChange={s('lat')} />
              </Field>
              <Field label="Longitude">
                <input className="input num" autoComplete="off" type="number" inputMode="decimal" step="any" min="-180" max="180" required value={shop.lng} onChange={s('lng')} />
              </Field>
            </div>
          </fieldset>
        </FormSection>

        <FormSection icon={IdCard} title="Licences">
          <div className="grid gap-3 sm:grid-cols-2">
            <Field label="NID">
              <input className="input num" inputMode="numeric" autoComplete="off" pattern="[0-9]{10}|[0-9]{13}|[0-9]{17}" title="NID: 10, 13 or 17 digits"
                     value={shop.nidNumber} onChange={s('nidNumber')} />
            </Field>
            <Field label="TIN">
              <input className="input num" inputMode="numeric" autoComplete="off" pattern="[0-9]{12}" title="TIN: 12 digits"
                     value={shop.tinNumber} onChange={s('tinNumber')} />
            </Field>
            <Field label="Trade licence">
              <input className="input num" autoComplete="off" maxLength={50} value={shop.tradeLicenceNumber} onChange={s('tradeLicenceNumber')} />
            </Field>
            <Field label="Valid until">
              <input className="input num" type="date" disabled={!shop.tradeLicenceNumber.trim()} value={shop.tradeLicenceExpiry} onChange={s('tradeLicenceExpiry')} />
            </Field>
          </div>
        </FormSection>

        <FormSection icon={Wallet} title="Payout">
          <div className="grid grid-cols-[120px_1fr] gap-3">
            <Picker label="Wallet" value={shop.mobileBankingProvider} options={WALLETS} onChange={(v) => setShop({ ...shop, mobileBankingProvider: v })} />
            <Field label="Wallet no.">
              <input className="input num" type="tel" inputMode="numeric" autoComplete="off" placeholder="01712345678" pattern="01[3-9][0-9]{8}"
                     title="Bangladeshi mobile number, e.g. 01712345678" required={!hasPayout} value={shop.mobileBankingNumber} onChange={s('mobileBankingNumber')} />
            </Field>
          </div>
          <div className="grid grid-cols-2 gap-3">
            <Field label="Bank"><input className="input" autoComplete="off" maxLength={100} required={hasBank} value={shop.bankName} onChange={s('bankName')} /></Field>
            <Field label="Account no."><input className="input num" inputMode="numeric" autoComplete="off" pattern="[0-9]{0,30}" title="Digits only" value={shop.bankAccountNumber} onChange={s('bankAccountNumber')} /></Field>
            <Field label="Holder"><input className="input" autoComplete="off" maxLength={100} required={hasBank} value={shop.bankAccountName} onChange={s('bankAccountName')} /></Field>
            <Field label="Branch"><input className="input" autoComplete="off" maxLength={100} value={shop.bankBranch} onChange={s('bankBranch')} /></Field>
          </div>
          {!hasPayout && <p className="text-xs text-muted">A wallet number or a bank account is required.</p>}
        </FormSection>

        <div className="space-y-3 pt-4">
          <ErrorMsg error={error} />
          <button className="btn w-full" disabled={busy}>
            {busy ? <><Loader2 className="size-4 animate-spin" aria-hidden /> Creating shop…</> : 'Create shop'}
          </button>
        </div>
      </form>
    </AuthLayout>
  )
}
