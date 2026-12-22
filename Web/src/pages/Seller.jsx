import { useMemo, useRef, useState } from 'react'
import { useLocation, useNavigate, useSearchParams } from 'react-router-dom'
import {
  ArrowLeft, ShoppingCart, BookOpen, Check, ChevronDown, ChevronRight, ImagePlus, MoreVertical, Pencil, ReceiptText, Trash2, Users, UserRound, Banknote, Wallet, ClipboardList, ExternalLink, LayoutDashboard, MessageSquare, Package,
  Minus, PackagePlus, Phone, Plus, Printer, Receipt, Video, Search, ShieldCheck, Store, X,
} from 'lucide-react'
import { ProductImage, Rating } from '../product-ui'
import { Accounts, Customers, DayBook, EXPENSE, METHODS, METHOD_LABEL, SectionHead } from './Books'
import { UNITS, api, isLoose, money, per, qty, upload } from '../api'
import {
  Console, Drawer, Empty, ErrorMsg, Fab, Field, FormSection, Picker, LocateButton, Segmented, StatusBadge, StitchTrail, Success, initials, timeAgo, useLoad,
  localPhone,
} from '../ui'

const LOW_STOCK = 5
const isLow = (l) => Number(l.stock) <= Number(l.reorderLevel ?? LOW_STOCK)

const notFoundAsNull = (e) => (e.status === 404 ? null : Promise.reject(e))
const isToday = (iso) => new Date(iso).toDateString() === new Date().toDateString()

export default function Seller() {
  const shop = useLoad(() => api('/api/sellers/me').catch(notFoundAsNull))

  if (shop.loading && shop.data === null && !shop.error) return <p className="text-muted">Loading your shop…</p>
  if (shop.error) return <ErrorMsg error={shop.error} />
  if (!shop.data) {
    return (
      <Onboarding step={0}>
        <ShopForm onSaved={shop.reload} />
      </Onboarding>
    )
  }
  if (shop.data.status === 'PENDING') {
    return (
      <Onboarding step={1} shop={shop.data}>
        <Verification />
      </Onboarding>
    )
  }
  return <Workspace shop={shop.data} onShopChange={shop.reload} />
}

// ---------------------------------------------------------------- onboarding

function Onboarding({ step, shop, children }) {
  return (
    <div className="mx-auto max-w-xl">
      <h1 className="text-lg font-semibold sm:text-xl">{shop ? shop.shopName : 'Open your shop'}</h1>
      <div className="mt-4 px-1">
        <StitchTrail steps={['Shop details', 'Documents', 'Verified']} done={step} tone="leaf" />
      </div>
      <div className="mt-5">{children}</div>
    </div>
  )
}

/** Create a shop (no `shop`) or edit the existing one. */
function ShopForm({ shop, onSaved }) {
  const [form, setForm] = useState(shop
    ? {
      shopName: shop.shopName, address: shop.address, upazila: shop.upazila || '', district: shop.district || '', lat: shop.lat, lng: shop.lng, deliveryRadiusM: shop.deliveryRadiusM,
      nidNumber: shop.nidNumber || '', tinNumber: shop.tinNumber || '', tradeLicenceNumber: shop.tradeLicenceNumber || '', tradeLicenceExpiry: shop.tradeLicenceExpiry || '', mobileBankingProvider: shop.mobileBankingProvider || 'BKASH', mobileBankingNumber: shop.mobileBankingNumber || '',
      bankName: shop.bankName || '', bankAccountName: shop.bankAccountName || '', bankAccountNumber: shop.bankAccountNumber || '', bankBranch: shop.bankBranch || '',
    }
    : {
      shopName: '', address: '', upazila: '', district: '', lat: '', lng: '', deliveryRadiusM: 5000, nidNumber: '', tinNumber: '', tradeLicenceNumber: '', tradeLicenceExpiry: '',
      mobileBankingProvider: 'BKASH', mobileBankingNumber: '', bankName: '', bankAccountName: '', bankAccountNumber: '', bankBranch: '',
    })
  const nidLocked = shop && shop.nidNumber && shop.status !== 'PENDING'
  const hasPayout = form.mobileBankingNumber.trim() || form.bankAccountNumber.trim()
  const [error, setError] = useState(null)
  const [saved, setSaved] = useState(false)
  const [busy, setBusy] = useState(false)
  const set = (k) => (e) => { setSaved(false); setForm({ ...form, [k]: e.target.type === 'tel' ? localPhone(e.target.value) : e.target.value }) }

  const submit = async (e) => {
    e.preventDefault()
    setError(null)
    setBusy(true)
    try {
      await api(shop ? '/api/sellers/me' : '/api/sellers', {
        method: shop ? 'PUT' : 'POST',
        body: {
          ...form, lat: Number(form.lat), lng: Number(form.lng), deliveryRadiusM: Number(form.deliveryRadiusM),
          nidNumber: form.nidNumber.trim() || null, tinNumber: form.tinNumber.trim() || null,
          tradeLicenceNumber: form.tradeLicenceNumber.trim() || null, tradeLicenceExpiry: form.tradeLicenceExpiry || null,
          mobileBankingProvider: form.mobileBankingNumber.trim() ? form.mobileBankingProvider : null,
        },
      })
      setSaved(true)
      onSaved()
    } catch (err) {
      setError(err)
    } finally {
      setBusy(false)
    }
  }

  return (
    <form onSubmit={submit} className="panel space-y-3 p-3 sm:p-4">
      {shop && <h2 className="font-semibold">Shop details</h2>}
      <Field label="Shop name"><input className="input" name="organization" autoComplete="organization" required maxLength={150} value={form.shopName} onChange={set('shopName')} /></Field>
      <Field label="Address">
        <input className="input" name="street-address" autoComplete="street-address" required maxLength={300} placeholder="Village, area or road" value={form.address} onChange={set('address')} />
      </Field>
      <div className="grid grid-cols-2 gap-2">
        <Field label="Upazila"><input className="input" autoComplete="address-level3" required maxLength={100} value={form.upazila} onChange={set('upazila')} /></Field>
        <Field label="District"><input className="input" autoComplete="address-level2" required maxLength={100} value={form.district} onChange={set('district')} /></Field>
      </div>
      <fieldset className="space-y-2">
        <legend className="sr-only">Shop location</legend>
        <div className="grid grid-cols-2 gap-2">
          <Field label="Latitude"><input className="input num" autoComplete="off" type="number" inputMode="decimal" step="any" min="-90" max="90" required value={form.lat} onChange={set('lat')} /></Field>
          <Field label="Longitude"><input className="input num" autoComplete="off" type="number" inputMode="decimal" step="any" min="-180" max="180" required value={form.lng} onChange={set('lng')} /></Field>
        </div>
        <LocateButton className="btn-quiet w-full" onPick={({ lat, lng }) => { setSaved(false); setForm({ ...form, lat, lng }) }} />
      </fieldset>
      <div className="grid gap-2 sm:grid-cols-2">
        <Field label="NID" hint={nidLocked ? 'Verified. Contact support to correct it.' : undefined}>
          <input className="input num" inputMode="numeric" autoComplete="off" pattern="[0-9]{10}|[0-9]{13}|[0-9]{17}" title="10, 13 or 17 digits"
                 disabled={nidLocked} value={form.nidNumber} onChange={set('nidNumber')} />
        </Field>
        <Field label="TIN">
          <input className="input num" inputMode="numeric" autoComplete="off" pattern="[0-9]{12}" title="TIN: 12 digits" value={form.tinNumber} onChange={set('tinNumber')} />
        </Field>
        <Field label="Trade licence"><input className="input num" autoComplete="off" maxLength={50} value={form.tradeLicenceNumber} onChange={set('tradeLicenceNumber')} /></Field>
        <Field label="Valid until">
          <input className="input num" type="date" disabled={!form.tradeLicenceNumber.trim()} value={form.tradeLicenceExpiry} onChange={set('tradeLicenceExpiry')} />
        </Field>
      </div>

      <fieldset className="space-y-3 border-t border-line pt-4">
        <legend className="float-left w-full text-sm font-semibold">Payout account</legend>
        <div className="grid grid-cols-[120px_1fr] gap-2">
          <Picker label="Wallet" value={form.mobileBankingProvider} options={[{ value: 'BKASH', label: 'bKash' }, { value: 'NAGAD', label: 'Nagad' }, { value: 'ROCKET', label: 'Rocket' }]}
                  onChange={(v) => { setSaved(false); setForm({ ...form, mobileBankingProvider: v }) }} />
          <Field label="Account no.">
            <input className="input num" type="tel" inputMode="numeric" autoComplete="off" placeholder="01712345678…" pattern="01[3-9][0-9]{8}" title="Bangladeshi mobile number, e.g. 01712345678"
                   required={!hasPayout} value={form.mobileBankingNumber} onChange={set('mobileBankingNumber')} />
          </Field>
        </div>
        <div className="grid grid-cols-2 gap-2">
          <Field label="Bank name"><input className="input" autoComplete="off" maxLength={100} required={!!form.bankAccountNumber.trim()} value={form.bankName} onChange={set('bankName')} /></Field>
          <Field label="Account no."><input className="input num" inputMode="numeric" autoComplete="off" pattern="[0-9]{0,30}" title="Digits only" value={form.bankAccountNumber} onChange={set('bankAccountNumber')} /></Field>
          <Field label="Holder"><input className="input" autoComplete="off" maxLength={100} required={!!form.bankAccountNumber.trim()} value={form.bankAccountName} onChange={set('bankAccountName')} /></Field>
          <Field label="Branch"><input className="input" autoComplete="off" maxLength={100} value={form.bankBranch} onChange={set('bankBranch')} /></Field>
        </div>
      </fieldset>
      <ErrorMsg error={error} />
      {shop && saved && <Success>Shop details saved.</Success>}
      <button className="btn w-full sm:w-auto" disabled={busy}>
        {busy ? 'Saving…' : shop ? 'Save changes' : 'Create shop'}
      </button>
    </form>
  )
}

/** Shows the latest verification request; lets the seller (re)send documents. */
function Verification() {
  const latest = useLoad(() => api('/api/verifications/me').catch(notFoundAsNull))
  const [url, setUrl] = useState('')
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)
  const req = latest.data

  const submit = async (e) => {
    e.preventDefault()
    setError(null)
    setBusy(true)
    try {
      await api('/api/verifications', { method: 'POST', body: { documentUrl: url } })
      await latest.reload()
    } catch (err) {
      setError(err)
    } finally {
      setBusy(false)
    }
  }

  if (latest.loading && !req) return <p className="text-muted">Loading…</p>
  if (req?.status === 'PENDING') {
    return (
      <div className="panel space-y-2 p-4 sm:p-5">
        <Success>Documents sent. Our team will check them and may visit your shop. This page shows “Verified” when you're approved.</Success>
        <a href={req.documentUrl} target="_blank" rel="noreferrer noopener" className="inline-flex min-h-10 items-center gap-1.5 text-sm font-medium underline underline-offset-2">
          View what you sent <ExternalLink className="size-3.5" aria-hidden />
        </a>
      </div>
    )
  }
  return (
    <form onSubmit={submit} className="panel space-y-3 p-3 sm:p-4">
      {req?.status === 'REJECTED' && (
        <ErrorMsg error={`Your documents were not accepted${req.note ? `: “${req.note}”` : '.'} Fix this and send them again.`} />
      )}
      <div className="flex gap-3">
        <ShieldCheck className="mt-0.5 size-5 shrink-0" aria-hidden />
        <div>
          <h2 className="font-semibold">Send your documents</h2>
          <p className="mt-0.5 text-sm text-muted">
            Put your NID, trade licence and proof of where your products come from in one shared folder (for example Google Drive), and paste the link.
          </p>
        </div>
      </div>
      <Field label="Documents">
        <input className="input" type="url" autoComplete="off" spellCheck={false} required maxLength={500} placeholder="https://drive.google.com/…" value={url} onChange={(e) => setUrl(e.target.value)} />
      </Field>
      <ErrorMsg error={error || latest.error} />
      <button className="btn w-full" disabled={busy}>{busy ? 'Sending…' : 'Send for verification'}</button>
    </form>
  )
}

// ---------------------------------------------------------------- workspace

const TABS = ['home', 'sell', 'stock', 'customers', 'accounts', 'daybook']

function Workspace({ shop, onShopChange }) {
  const [params, setParams] = useSearchParams()
  const tab = TABS.includes(params.get('tab')) ? params.get('tab') : 'home'
  const setTab = (t, product) => { setParams(product ? { tab: t, product } : { tab: t }, { replace: true }); window.scrollTo({ top: 0 }) }
  const products = useLoad(() => api('/api/catalog/products'))
  const listings = useLoad(() => api('/api/listings/me'))
  const shopSales = useLoad(() => api('/api/shop-sales'))
  const [saleMsg, setSaleMsg] = useState(null)
  const [selling, setSelling] = useState(false)
  const [shopOpen, setShopOpen] = useState(false)
  const productById = useMemo(() => new Map((products.data || []).map((p) => [p.id, p])), [products.data])
  const categories = useLoad(() => api('/api/catalog/categories'))
  // a listing's product group (Fruits, Grocery…): the top of its product's category tree
  const groupOf = useMemo(() => {
    const cats = new Map((categories.data || []).map((c) => [c.id, c]))
    return (l) => { let c = cats.get(productById.get(l.productId)?.categoryId); while (c?.parentId && cats.get(c.parentId)) c = cats.get(c.parentId); return c || { id: 0, name: 'Other' } }
  }, [categories.data, productById])

  const identity = (
    <div className="flex items-center gap-2.5">
      <span className="grid size-10 shrink-0 place-items-center rounded-xl bg-ink text-sm font-semibold text-white">{initials(shop.shopName)}</span>
      <div className="min-w-0">
        <p className="truncate font-semibold leading-tight">{shop.shopName}</p>
        <p className="flex items-center gap-1 text-xs text-muted">
          {shop.status === 'VERIFIED' ? <><ShieldCheck className="size-3.5" aria-hidden /> Verified shop</> : <StatusBadge status={shop.status} />}
        </p>
      </div>
    </div>
  )

  return (
    <Console identity={identity} value={tab} onChange={setTab} tabs={[
      { id: 'home', label: 'Home', icon: LayoutDashboard },
      { id: 'sell', label: 'Sells', icon: Receipt },
      { id: 'stock', label: 'Stock', icon: Package },
      { id: 'customers', label: 'Customers', icon: Users },
      { id: 'accounts', label: 'Accounts', icon: Wallet },
      { id: 'daybook', label: 'Day book', icon: BookOpen },
    ]}>
      {shop.status === 'SUSPENDED' && (
        <ErrorMsg error="Your shop is suspended. Contact support to resolve it." />
      )}
      {tab === 'home' && <Inventory listings={listings} productById={productById} groupOf={groupOf} go={setTab} onSell={(l) => { setSaleMsg(null); setSelling(l) }} />}
      {tab === 'sell' && <SalesLog shop={shop} sales={shopSales} listings={listings} done={saleMsg} onNew={() => { setSaleMsg(null); setSelling(true) }} />}
      {selling && (
        <Counter key={selling === true ? 'new' : selling.id} preset={selling === true ? null : selling} listings={listings} productById={productById} groupOf={groupOf} sales={shopSales}
                 onClose={() => { setSelling(false); if (saleMsg && tab !== 'sell') setTab('sell') }} onDone={setSaleMsg} />
      )}
      {tab === 'stock' && listings.data && products.data && (
        <StockIn key={params.get('product') || ''} preset={params.get('product') || ''} products={products} listings={listings} productById={productById} groupOf={groupOf} />
      )}
      {tab === 'customers' && <Customers />}
      {tab === 'daybook' && <DayBook />}
      {tab === 'accounts' && (
        <>
          <Accounts onShop={() => setShopOpen(true)} go={setTab} />
          {shopOpen && (
            <Drawer title="My shop" wide onClose={() => setShopOpen(false)}>
              <ShopTab shop={shop} onShopChange={onShopChange} />
            </Drawer>
          )}
        </>
      )}
    </Console>
  )
}

// ---------------------------------------------------------------- sell in shop

/** A sale line is worth weight × price for goods priced by weight (crates sold per kg), else quantity × price. */
const amountOf = (x) => Number((x.weight != null ? x.weight : x.quantity) || 0) * Number(x.unitPrice || 0)
const newLine = (l) => ({ listingId: l.id, quantity: 1, unitPrice: l.price ?? '', ...(l.priceUnit ? { weight: '' } : {}) })


/** Counter sale for walk-in customers. */
function Counter({ preset, listings, productById, groupOf, sales, onClose, onDone }) {
  const [group, setGroup] = useState(preset ? String(groupOf(preset).id) : '') // kept between items: the next one is often from the same group
  const [lines, setLines] = useState(preset ? [newLine(preset)] : []) // { listingId, quantity, unitPrice, weight? }; newest on top
  const [method, setMethod] = useState('CASH')
  const [buyer, setBuyer] = useState({ buyerName: '', buyerPhone: '' })
  const [known, setKnown] = useState(null) // name the system filled in from the phone
  const [discount, setDiscount] = useState('')
  const [paid, setPaid] = useState('') // empty = paid in full; more than the total = cash handed over, the rest is change
  const [done, setDone] = useState(null) // the last sale, shown while the next one starts
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)
  const setPhone = async (phone) => {
    setBuyer((b) => ({ ...b, buyerPhone: phone }))
    setKnown(null)
    if (!/^01[3-9]\d{8}$/.test(phone)) return
    const found = await api(`/api/shop-sales/buyer?phone=${phone}`).catch(() => null)
    if (found?.name) { setKnown(found); setBuyer((b) => (b.buyerPhone === phone ? { ...b, buyerName: found.name } : b)) }
  }

  const name = (l) => productById.get(l.productId)?.name || `Product #${l.productId}`
  const all = listings.data || []
  const byId = new Map(all.map((l) => [l.id, l]))
  const inCart = (id) => lines.find((x) => x.listingId === id)
  const groups = [...new Map(all.map((l) => [groupOf(l).id, groupOf(l)])).values()].sort((a, b) => a.name.localeCompare(b.name))
  const inGroup = all.filter((l) => String(groupOf(l).id) === group).sort((a, b) => name(a).localeCompare(name(b)))
  const canAdd = (l) => Number(l.stock) > 0 && !(inCart(l.id) && Number(inCart(l.id).quantity) + 1 > Number(l.stock))

  const gross = lines.reduce((s, x) => s + amountOf(x), 0)
  const total = Math.max(gross - Number(discount || 0), 0)
  const change = paid !== '' && Number(paid) > total ? Math.round((Number(paid) - total) * 100) / 100 : 0
  const due = paid === '' || change > 0 ? 0 : Math.max(Math.round((total - Number(paid)) * 100) / 100, 0)
  const needBuyer = due > 0 // a due goes on the customer's account, so we need who they are
  const update = (id, patch) => setLines(lines.map((x) => (x.listingId === id ? { ...x, ...patch } : x)))
  const add = (l, n = 1) => {
    setDone(null)
    const x = inCart(l.id)
    const quantity = Math.min((x ? Number(x.quantity) : 0) + n, Number(l.stock))
    if (x) update(l.id, { quantity })
    else setLines([{ ...newLine(l), quantity }, ...lines])
  }
  const submit = async (e) => {
    e.preventDefault()
    setError(null)
    setBusy(true)
    try {
      await api('/api/shop-sales', {
        method: 'POST',
        body: {
          ...buyer, channel: 'OFFLINE', paymentMethod: method, customerId: known?.customerId ?? null,
          discount: Number(discount || 0), paid: paid === '' || change > 0 ? null : Number(paid),
          items: lines.map((x) => ({ listingId: x.listingId, quantity: Number(x.quantity), unitPrice: Number(x.unitPrice), ...(x.weight != null ? { weight: Number(x.weight) } : {}) })),
        },
      })
      const msg = due > 0 ? `Sale recorded: ${money(total)}, ${money(total - due)} paid, ${money(due)} on ${buyer.buyerName}'s due.`
        : `Sale recorded: ${money(total)} by ${METHOD_LABEL[method]}.${change > 0 ? ` Change ${money(change)}.` : ''}`
      // stays open for the next customer
      setDone(msg)
      onDone(msg)
      setLines([])
      setDiscount('')
      setPaid('')
      setMethod('CASH')
      setBuyer({ buyerName: '', buyerPhone: '' })
      setKnown(null)
      listings.reload()
      sales.reload()
    } catch (err) {
      setError(err)
    } finally {
      setBusy(false)
    }
  }

  // Group first, then one of its products: picking a product puts it in the sale and leaves Product empty for the next
  const finder = (
    <section aria-label="Products" className="grid grid-cols-2 gap-2">
      <Picker label="Group" value={group} onChange={setGroup} options={groups.map((c) => ({ value: String(c.id), label: c.name }))} />
      <Picker label="Product" value="" disabled={!group} placeholder={group ? 'Select' : 'Group first'}
              onChange={(id) => add(byId.get(Number(id)))}
              options={inGroup.filter(canAdd).map((l) => ({ value: String(l.id), label: name(l),
                hint: `${l.price == null ? '' : `${money(l.price)}${per(l.priceUnit || l.unit)} · `}${qty(Number(l.stock) - Number(inCart(l.id)?.quantity || 0), l.unit)}` }))} />
    </section>
  )

  const cart = (
    <section aria-label="Items" className="space-y-3">
      {lines.length === 0
        ? <p className="rounded-lg border border-dashed border-line px-3 py-6 text-center text-sm text-muted">No items</p>
        : (
          <ul className="divide-y divide-line rounded-lg border border-line">
            {lines.map((x) => {
              const l = byId.get(x.listingId)
              return (
                <li key={x.listingId} className="space-y-1.5 px-3 py-2">
                  <div className="flex items-center gap-2">
                    <span className="min-w-0 flex-1 truncate text-sm font-medium">{l ? name(l) : `Listing #${x.listingId}`}</span>
                    <span className="num text-sm font-semibold">{money(amountOf(x))}</span>
                    <button type="button" className="-mr-1.5 inline-flex size-8 items-center justify-center rounded-md text-muted hover:bg-brand-50 hover:text-ink"
                            aria-label={`Remove ${l ? name(l) : 'item'}`} onClick={() => setLines(lines.filter((y) => y !== x))}>
                      <X className="size-4" aria-hidden />
                    </button>
                  </div>
                  <div className={`grid grid-cols-2 items-end gap-2 ${x.weight != null ? 'sm:grid-cols-3' : ''}`}>
                    <div className="flex h-10 items-center rounded-lg border border-line">
                      <button type="button" className="inline-flex size-9 shrink-0 items-center justify-center" aria-label="One less"
                              disabled={Number(x.quantity) <= 1} onClick={() => update(x.listingId, { quantity: Number(x.quantity) - 1 })}>
                        <Minus className="size-4" aria-hidden />
                      </button>
                      <input className="num w-full min-w-0 bg-transparent text-center text-sm outline-none" type="number" inputMode="decimal" step={isLoose(l?.unit) ? '0.001' : '1'} min={isLoose(l?.unit) ? '0.001' : '1'} max={l?.stock} required
                             aria-label={`Quantity in ${l ? UNITS[l.unit][1] : 'units'}`} value={x.quantity} onChange={(e) => update(x.listingId, { quantity: e.target.value })} />
                      <button type="button" className="inline-flex size-9 shrink-0 items-center justify-center" aria-label="One more"
                              disabled={l && Number(x.quantity) + 1 > Number(l.stock)} onClick={() => update(x.listingId, { quantity: Number(x.quantity) + 1 })}>
                        <Plus className="size-4" aria-hidden />
                      </button>
                    </div>
                    {x.weight != null && (
                      <Field label="Weight" suffix={UNITS[l?.priceUnit || 'KG'][0]}>
                        <input className="input num" type="number" inputMode="decimal" min="0.001" step="0.001" required placeholder="0" autoFocus={x.weight === ''} value={x.weight}
                               onChange={(e) => update(x.listingId, { weight: e.target.value })} />
                      </Field>
                    )}
                    <Field label="Price" prefix="৳" suffix={l ? per(l.priceUnit || l.unit) : ''}>
                      <input className="input num" type="number" inputMode="decimal" min="0" step="0.01" required value={x.unitPrice}
                             onChange={(e) => update(x.listingId, { unitPrice: e.target.value })} />
                    </Field>
                  </div>
                </li>
              )
            })}
          </ul>
        )}

      {lines.length > 0 && (
        <>
          <div className="grid grid-cols-3 gap-1 rounded-lg border border-line p-0.5 sm:grid-cols-6" role="group" aria-label="Paid by">
            {METHODS.map(([id, text]) => (
              <button key={id} type="button" aria-pressed={method === id} onClick={() => setMethod(id)}
                      className={`min-h-9 rounded-md text-xs font-medium ${method === id ? 'bg-ink text-white' : 'text-muted hover:text-ink'}`}>{text}</button>
            ))}
          </div>
          <div className="grid grid-cols-2 gap-2">
            <Field label="Discount" prefix="৳">
              <input className="input num" type="number" inputMode="decimal" min="0" max={gross} step="0.01" placeholder="0" value={discount} onChange={(e) => setDiscount(e.target.value)} />
            </Field>
            <Field label="Paid" prefix="৳">
              <input className="input num" type="number" inputMode="decimal" min="0" step="0.01" placeholder={String(Math.round(total * 100) / 100)}
                     value={paid} onChange={(e) => setPaid(e.target.value)} />
            </Field>
          </div>
          {change > 0 && <p className="num -mt-1 text-sm font-semibold">Change {money(change)}</p>}

          <details className="rounded-lg border border-line px-3" open={needBuyer || !!buyer.buyerPhone || undefined}>
            <summary className="flex min-h-10 cursor-pointer list-none items-center gap-2 text-sm font-medium [&::-webkit-details-marker]:hidden">
              <UserRound className="size-4 text-muted" aria-hidden />
              <span className="min-w-0 flex-1 truncate">{buyer.buyerName || 'Walk-in customer'}</span>
              {needBuyer && !buyer.buyerName && <span className="text-xs font-semibold">Required</span>}
              <ChevronDown className="size-4 text-muted" aria-hidden />
            </summary>
            <div className="space-y-2 pb-3">
              <div className="grid grid-cols-2 gap-2">
                <Field label="Phone">
                  <input className="input num" type="tel" inputMode="numeric" pattern="01[3-9][0-9]{8}" placeholder="01XXXXXXXXX" autoComplete="off"
                         required={needBuyer} value={buyer.buyerPhone} onChange={(e) => setPhone(localPhone(e.target.value))} />
                </Field>
                <Field label="Name">
                  <input className="input" maxLength={100} autoComplete="off" required={needBuyer} value={buyer.buyerName}
                         onChange={(e) => { setKnown(null); setBuyer({ ...buyer, buyerName: e.target.value }) }} />
                </Field>
              </div>
              {known && <p className="hint -mt-1">{known.customerId ? 'Your customer' : known.registered ? 'Registered customer' : 'Bought here before'}</p>}
              {due > 0 && <p className="hint -mt-1">Phone and name are required to leave a due.</p>}
            </div>
          </details>
        </>
      )}
    </section>
  )

  return (
    <Drawer title="New sale" full onClose={onClose} footer={(
      <div className="mx-auto max-w-xl space-y-2">
        <div className="flex items-baseline justify-between">
          <span className="text-sm text-muted">
            {lines.length ? <>{lines.length} {lines.length === 1 ? 'item' : 'items'} · {due > 0 ? <span className="num font-semibold text-ink">due {money(due)}</span> : METHOD_LABEL[method]}</> : ' '}
          </span>
          <span className="num text-xl font-semibold">{money(total)}</span>
        </div>
        <ErrorMsg error={error} />
        <button form="sale-form" className="btn w-full" disabled={busy || lines.length === 0}>{busy ? 'Saving…' : 'Record sale'}</button>
      </div>
    )}>
      <form id="sale-form" onSubmit={submit} className="mx-auto max-w-xl space-y-3" aria-label="New sale">
        <Success>{done}</Success>
        <ErrorMsg error={listings.error || sales.error} />
        {finder}
        {cart}
      </form>
    </Drawer>
  )
}

/** A product's varieties in this shop (আম → হিমসাগর, ল্যাংড়া…): tap one in stock to sell it, or restock it. */
function Varieties({ title, items, productById, onSell, onRestock, onClose }) {
  const short = (name) => (name.startsWith(`${title} - `) ? name.slice(title.length + 3) : name)
  const sorted = [...items].sort((a, b) => Number(Number(b.stock) > 0) - Number(Number(a.stock) > 0))
  return (
    <Drawer title={title} onClose={onClose}>
      <ul className="divide-y divide-line rounded-lg ring-1 ring-line">
        {sorted.map((l) => {
          const p = productById.get(l.productId)
          const out = Number(l.stock) === 0
          return (
            <li key={l.id} className="flex items-center gap-1 pr-1">
              <button type="button" onClick={() => (out ? onRestock(l) : onSell(l))} aria-label={out ? `Restock ${p?.name}` : `Sell ${p?.name}`}
                      className="flex min-h-16 min-w-0 flex-1 items-center gap-3 py-2 pl-2.5 text-left">
                <ProductImage src={p?.imageUrl} className={`size-12 shrink-0 rounded-lg ${out ? 'grayscale' : ''}`} />
                <span className="min-w-0 flex-1">
                  <span className="block truncate font-medium">{short(p?.name || `Product #${l.productId}`)}</span>
                  <span className="num block text-sm"><span className="font-semibold">{priceText(l)}</span>
                    <span className={out || isLow(l) ? 'font-semibold' : 'text-muted'}> · {out ? 'Out of stock' : `${qty(l.stock, l.unit)} left`}</span></span>
                </span>
                {!out && <span className="badge shrink-0 bg-ink text-white">Sell</span>}
              </button>
              <button type="button" className="inline-flex size-10 shrink-0 items-center justify-center rounded-lg text-muted hover:bg-brand-50 hover:text-ink"
                      aria-label={`Add stock or edit ${p?.name}`} onClick={() => onRestock(l)}><PackagePlus className="size-4" aria-hidden /></button>
            </li>
          )
        })}
      </ul>
    </Drawer>
  )
}

/** A receipt to print or save as PDF: only this slip goes on paper. */
function Slip({ shop, title, number, at, buyer, address, lines, discount, total, paid, method, onVoid, voiding, onClose }) {
  const due = Number(total) - Number(paid ?? total)
  return (
    <Drawer title={title} onClose={onClose} footer={(
      <div className="flex gap-2">
        {onVoid && <button type="button" className="btn-quiet flex-1" disabled={voiding} onClick={onVoid}>{voiding ? 'Voiding…' : 'Void sale'}</button>}
        <button type="button" className="btn flex-1" onClick={() => window.print()}><Printer className="size-4" aria-hidden /> Print</button>
      </div>
    )}>
      <div className="print-area space-y-3 text-sm">
        <div>
          <p className="text-base font-semibold">{shop.shopName}</p>
          <p className="text-xs text-muted">{shop.address}</p>
        </div>
        <p className="num flex justify-between gap-3 border-y border-line py-1.5 text-xs">
          <span className="font-semibold">{title} #{number}</span><span className="text-muted">{fmtDate(at)}</span>
        </p>
        {(buyer || address) && (
          <p className="text-xs">
            {buyer && <span className="block font-medium">{buyer}</span>}
            {address && <span className="block text-muted">{address}</span>}
          </p>
        )}
        <table className="w-full">
          <tbody className="divide-y divide-line">
            {lines.map((l, n) => (
              <tr key={n}>
                <td className="py-1.5 pr-2">
                  <span className="block font-medium">{l.name}</span>
                  <span className="num block text-xs text-muted">{l.qty} × {money(l.unitPrice)}</span>
                </td>
                <td className="num py-1.5 text-right align-top font-semibold">{money(l.amount)}</td>
              </tr>
            ))}
          </tbody>
        </table>
        <dl className="num space-y-1 border-t border-line pt-2">
          {Number(discount) > 0 && <div className="flex justify-between text-muted"><dt>Discount</dt><dd>− {money(discount)}</dd></div>}
          <div className="flex justify-between text-base font-semibold"><dt>Total</dt><dd>{money(total)}</dd></div>
          {paid != null && <div className="flex justify-between text-muted"><dt>Paid · {method}</dt><dd>{money(paid)}</dd></div>}
          {due > 0 && <div className="flex justify-between font-semibold"><dt>Due</dt><dd>{money(due)}</dd></div>}
          {paid == null && <div className="flex justify-between text-muted"><dt>Payment</dt><dd>{method}</dd></div>}
        </dl>
      </div>
    </Drawer>
  )
}

/** Every shop sale (voidable), newest first. */
function SalesLog({ shop, sales, listings, done, onNew }) {
  const [slip, setSlip] = useState(null) // the shop sale whose receipt is open
  const [voiding, setVoiding] = useState(null)
  const [error, setError] = useState(null)
  const rows = (sales.data || []).map(({ sale, items }) => ({
      key: `s${sale.id}`, at: sale.createdAt, total: sale.total, paid: sale.paid, items, shop: true, sale, done: !sale.voidedAt,
      meta: `${METHOD_LABEL[sale.paymentMethod]}${sale.buyerName ? ` · ${sale.buyerName}` : ''}${Number(sale.total) > Number(sale.paid) ? ` · due ${money(sale.total - sale.paid)}` : ''}${sale.voidedAt ? ' · Voided' : ''}`,
    })).sort((a, b) => new Date(b.at) - new Date(a.at))
  const todays = rows.filter((r) => r.done && isToday(r.at))
  const sum = (list, k = 'total') => list.reduce((n, r) => n + Number(r[k]), 0)

  const voidSale = async (sale) => {
    if (!window.confirm(`Void sale #${sale.id} (${money(sale.total)})? Its stock goes back.`)) return
    setVoiding(sale.id)
    setError(null)
    try {
      await api(`/api/shop-sales/${sale.id}/void`, { method: 'POST' })
      setSlip(null)
      listings.reload()
      sales.reload()
    } catch (err) {
      setError(err)
    } finally {
      setVoiding(null)
    }
  }

  return (
    <div className="space-y-4">
    <SectionHead title="Sells">
      <button type="button" className="btn max-sm:hidden" onClick={onNew}><Plus className="size-4" aria-hidden /> Sale</button>
    </SectionHead>
    <Success>{done}</Success>
    <Fab label="Sale" onClick={onNew} />
    {/* Today at a glance (tradebazaar's Today panel) */}
    <section className="panel grid grid-cols-3 divide-x divide-line py-3 text-center" aria-label="Today">
      {[['Today', sum(todays)], ['Received', sum(todays, 'paid')], ['Due', sum(todays) - sum(todays, 'paid')]].map(([label, value], i) => (
        <div key={label} className="min-w-0 px-2">
          <p className="text-xs text-muted">{label}{i === 0 && <span className="num"> · {todays.length}</span>}</p>
          <p className={`num truncate font-semibold ${i === 0 ? 'text-lg' : 'text-sm'}`}>{money(value)}</p>
        </div>
      ))}
    </section>
    <ErrorMsg error={error || sales.error} />
    <section className="panel" aria-label="Sales">
      {sales.data && rows.length === 0 && <Empty icon={Receipt} title="No sales yet" />}
      {/* tap a sale for its receipt: print or void it there */}
      <ul className="divide-y divide-line">
        {rows.slice(0, 100).map((r) => (
          <li key={r.key}>
           <button type="button" onClick={() => setSlip(r)} aria-label={`Sale #${r.sale.id}, ${money(r.total)}`}
                   className={`flex w-full items-center gap-3 px-4 py-2.5 text-left hover:bg-brand-50 ${r.done ? '' : 'text-muted'}`}>
            <span className="min-w-0 flex-1">
              <span className="block truncate text-sm font-medium">{r.items.map((i) => (i.unit ? `${qty(i.quantity, i.unit)}${i.weight != null ? ` (${qty(i.weight, i.priceUnit)})` : ''} ${i.productName}` : `${i.quantity} × ${i.productName}`)).join(', ')}</span>
              <span className="block truncate text-xs text-muted">{r.meta} · {timeAgo(r.at)}</span>
            </span>
            <span className={`num text-sm font-semibold ${r.done ? '' : 'line-through'}`}>{money(r.total)}</span>
            <ChevronRight className="size-4 shrink-0 text-muted" aria-hidden />
           </button>
          </li>
        ))}
      </ul>
    </section>
    {slip && (
      <Slip shop={shop} title="Receipt" number={slip.sale.id} at={slip.sale.createdAt} onClose={() => setSlip(null)}
            buyer={[slip.sale.buyerName, slip.sale.buyerPhone].filter(Boolean).join(' · ')}
            lines={slip.items.map((i) => ({ name: i.productName, qty: i.weight != null ? `${qty(i.quantity, i.unit)} · ${qty(i.weight, i.priceUnit)}` : qty(i.quantity, i.unit), unitPrice: i.unitPrice, amount: amountOf(i) }))}
            discount={slip.sale.discount} total={slip.sale.total} paid={slip.sale.paid} method={METHOD_LABEL[slip.sale.paymentMethod]}
            onVoid={slip.done ? () => voidSale(slip.sale) : null} voiding={voiding === slip.sale.id} />
    )}
    </div>
  )
}

// ---------------------------------------------------------------- home: inventory


/** Everything the shop holds: totals at cost and at price, and each product's stock. */
function Inventory({ listings, productById, groupOf, go, onSell }) {
  const [q, setQ] = useState('')
  const [only, setOnly] = useState('') // one product group (Grocery…), or '' for all
  const [group, setGroup] = useState(null) // the product whose varieties are open
  const all = listings.data || []
  const batches = useLoad(() => api('/api/listings/me/batches'), [listings.data])
  const expiring = new Set((batches.data || []).filter((b) => b.expiresOn && daysLeft(b.expiresOn) <= EXPIRY_SOON).map((b) => b.listingId))
  const name = (l) => productById.get(l.productId)?.name || `Product #${l.productId}`
  // a variety sits under its product: হিমসাগর and ল্যাংড়া both open আম
  const parentOf = (l) => productById.get(l.productId)?.parentId ?? l.productId
  const shown = all.filter((l) => (!only || String(groupOf(l).id) === only) && name(l).toLowerCase().includes(q.trim().toLowerCase()))
    .sort((a, b) => groupOf(a).name.localeCompare(groupOf(b).name) || name(a).localeCompare(name(b)))
  // product groups (Grocery, Snacks…), each holding its products; a product's varieties share one tile
  const sections = []
  for (const l of shown) {
    const c = groupOf(l)
    let sec = sections.find((x) => x.id === c.id)
    if (!sec) sections.push(sec = { id: c.id, name: c.name, imageUrl: c.imageUrl, items: [], groups: [] })
    sec.items.push(l)
    const g = sec.groups.find((x) => x.id === parentOf(l))
    if (g) g.items.push(l)
    else sec.groups.push({ id: parentOf(l), items: [l] })
  }
  const groupName = (id) => productById.get(id)?.name || `Product #${id}`
  const open = group != null && all.filter((l) => parentOf(l) === group)
  const cards = !only && !q.trim() // home opens on group cards; tap one to see its products
  // only groups with something to sell; an all-sold-out group comes back once restocked (search still finds its products)
  const stocked = sections.filter((sec) => sec.items.some((l) => Number(l.stock) > 0))
  const openGroup = sections.find((sec) => String(sec.id) === only)
  const tile = (sec) => {
    const count = sec.items.length
    const out = count - sec.items.filter((l) => Number(l.stock) > 0).length
    // the group's own combined photo (as on the shop home page), else one of its products
    const photo = sec.imageUrl || sec.groups.map((g) => productById.get(g.id)?.imageUrl || productById.get(g.items[0].productId)?.imageUrl).find(Boolean)
    return (
      <li key={sec.id}>
        <button type="button" onClick={() => setOnly(String(sec.id))} aria-label={`Open ${sec.name}`}
                className="group block w-full overflow-hidden rounded-xl border border-line bg-white text-left transition-colors hover:border-ink focus-visible:border-ink">
          <ProductImage src={photo} className="aspect-square w-full" />
          <span className="block border-t border-line px-2.5 py-2">
            <span className="block truncate text-sm leading-5 font-semibold">{sec.name}</span>
            <span className="num block truncate text-xs text-muted">{count} {count === 1 ? 'product' : 'products'}{out ? ` · ${out} out` : ''}</span>
          </span>
        </button>
      </li>
    )
  }

  return (
    <section className="space-y-3" aria-label="Inventory">
      <SectionHead title="Inventory" />
      <Fab label="Stock" onClick={() => go('stock', 'new')} />
      <ErrorMsg error={listings.error} />

      <div className="panel">
        <div className="flex items-center gap-2 border-b border-line py-2 pr-2 pl-4">
          <label className="flex min-w-0 flex-1 items-center gap-2">
            <Search className="size-4 shrink-0 text-muted" aria-hidden />
            <span className="sr-only">Find a product</span>
            <input className="min-h-10 w-full bg-transparent text-sm outline-none" type="search" placeholder="Find a product…" autoComplete="off" value={q} onChange={(e) => { setQ(e.target.value); setOnly('') }} />
          </label>
          <button className="btn max-sm:hidden" onClick={() => go('stock', 'new')}><Plus className="size-4" aria-hidden /> Stock</button>
        </div>
        {openGroup && only && (
          <div className="flex items-center gap-1 border-b border-line py-1 pr-4 pl-1">
            <button type="button" onClick={() => setOnly('')} className="inline-flex size-10 items-center justify-center rounded-lg hover:bg-brand-50" aria-label="All groups">
              <ArrowLeft className="size-4" aria-hidden />
            </button>
            <h2 className="min-w-0 flex-1 truncate text-sm font-semibold">{openGroup?.name || 'Group'}</h2>
            <span className="num text-xs text-muted">{shown.length} {shown.length === 1 ? 'product' : 'products'}</span>
          </div>
        )}
        {listings.data && !cards && shown.length === 0 && (
          <Empty icon={Store} title={all.length ? 'No match' : 'No stock yet'} />
        )}
        {cards && listings.data && (
          stocked.length ? <ul className="grid grid-cols-2 gap-2.5 p-3 sm:grid-cols-4 lg:grid-cols-5">{stocked.map(tile)}</ul>
            : <Empty icon={Store} title="No stock yet" />
        )}
        {!cards && shown.length > 0 && (
          <table className="block w-full text-left text-sm sm:table">
            <thead className="hidden border-b border-line bg-cotton text-xs font-semibold uppercase tracking-wide text-muted sm:table-header-group">
              <tr>
                <th className="px-4 py-2 font-semibold">Product</th>
                <th className="px-4 py-2 text-right font-semibold">Cost</th>
                <th className="px-4 py-2 text-right font-semibold">Price</th>
                <th className="px-4 py-2 text-right font-semibold">Stock</th>
                <th className="w-32 px-2 py-2"><span className="sr-only">Sell or add stock</span></th>
              </tr>
            </thead>
            {sections.map((sec) => (
            <tbody key={sec.id} className="block divide-y divide-line border-b border-line sm:table-row-group">
              {!only && <tr className="flex bg-cotton sm:table-row"><th colSpan={5} className="flex-1 px-4 py-1.5 text-left text-sm font-semibold">{sec.name} <span className="num ml-1 text-xs font-normal text-muted">{sec.items.length}</span></th></tr>}
              {sec.items.map((l) => {
                const out = Number(l.stock) === 0
                const low = !out && isLow(l)
                const stockText = out ? 'Out of stock' : `${qty(l.stock, l.unit)} left${expiring.has(l.id) ? ' · expiring' : ''}`
                return (
                  <tr key={l.id} className="flex items-center gap-3 px-4 py-2.5 sm:table-row sm:p-0">
                    <td className="min-w-0 flex-1 sm:px-4 sm:py-2.5">
                      <button type="button" onClick={() => setGroup(parentOf(l))} className="flex items-center gap-2.5 text-left hover:underline" aria-label={`Open ${name(l)}`}>
                        <ProductImage src={productById.get(l.productId)?.imageUrl} small className="size-10 shrink-0 rounded-lg" />
                        <span className="min-w-0">
                          <span className="block truncate font-medium">{name(l)}</span>
                          <span className="block truncate text-xs text-muted">
                            <span className="num font-semibold text-ink sm:hidden">{priceText(l)} · </span>
                            <span className={`sm:hidden ${out || low || expiring.has(l.id) ? 'font-semibold text-ink' : ''}`}>{stockText}</span>
                          </span>
                        </span>
                      </button>
                    </td>
                    <td className="num hidden text-muted sm:table-cell sm:px-4 sm:py-2.5 sm:text-right">{l.costPrice == null ? '–' : `${money(l.costPrice)}${per(l.unit)}`}</td>
                    <td className="num hidden font-semibold sm:table-cell sm:px-4 sm:py-2.5 sm:text-right">{priceText(l)}</td>
                    <td className="num hidden sm:table-cell sm:px-4 sm:py-2.5 sm:text-right">
                      <span className={out || low || expiring.has(l.id) ? 'font-semibold' : ''}>{stockText}</span>
                      {low && <span className="ml-1.5 inline-block size-2 rounded-full bg-ink align-middle" aria-label="low stock" />}
                    </td>
                    <td className="whitespace-nowrap sm:px-2 sm:py-2.5 sm:text-right">
                      {!out && <button type="button" className="btn-quiet" aria-label={`Sell ${name(l)}`} onClick={() => onSell(l)}><ShoppingCart className="size-4" aria-hidden /> Sell</button>}
                      <button className="inline-flex size-10 items-center justify-center rounded-lg align-middle text-muted hover:bg-brand-50 hover:text-ink"
                              aria-label={`Add stock or edit ${name(l)}`} onClick={() => go('stock', l.productId)}>
                        <PackagePlus className="size-4" aria-hidden />
                      </button>
                    </td>
                  </tr>
                )
              })}
            </tbody>
            ))}
          </table>
        )}
      </div>
      {open && (
        <Varieties title={groupName(group)} items={open} productById={productById} onClose={() => setGroup(null)}
                   onSell={(l) => { setGroup(null); onSell(l) }} onRestock={(l) => { setGroup(null); go('stock', l.productId) }} />
      )}
    </section>
  )
}

// ---------------------------------------------------------------- stock

const UNIT_NAMES = { PCS: 'Piece', KG: 'KG', LITRE: 'Litre', DOZEN: 'Dozen', BOX: 'Box', CRATE: 'Crate', BAG: 'Bag', PACK: 'Pack' }
const fmtDate = (iso) => new Date(iso).toLocaleString('en-GB', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' })
/** A shipment's name: its product and the day it came, e.g. আম_11_Nov; two products: আম+লিচু_11_Nov. */
const shipmentName = (v) => {
  const names = [...new Set(v.items.map((i) => i.productName.split(' - ')[0]))]
  const d = new Date(v.purchase.createdAt)
  return `${names.join('+') || 'Shipment'}_${d.getDate()}_${d.toLocaleDateString('en-GB', { month: 'short' })}`
}
/** Expiry dates are plain days (2026-11-16). */
const dayOf = (iso) => new Date(`${iso}T00:00`)
const daysLeft = (iso) => Math.round((dayOf(iso) - new Date(new Date().toDateString())) / 86400000)
const expiryText = (iso) => {
  const d = daysLeft(iso)
  const day = dayOf(iso).toLocaleDateString('en-GB', { day: 'numeric', month: 'short' })
  return d < 0 ? `Expired ${day}` : d === 0 ? 'Expires today' : `Expires ${day}`
}
const EXPIRY_SOON = 3 // days; the same lead the morning alert uses
/** A product received without a price isn't on sale yet. */
const priceText = (l) => (l.price == null ? 'No price' : `${money(l.price)}${per(l.priceUnit || l.unit)}`)
/** A shipment is one product, so it shows that product's photo; its varieties (হিমসাগর, ল্যাংড়া) are the same আম. */
const shipmentImage = (v, productById) => {
  const p = productById.get(v.items[0]?.productId)
  return productById.get(p?.parentId)?.imageUrl || p?.imageUrl || v.items[0]?.imageUrl
}
const varietyOf = (name) => name.split(' - ').slice(1).join(' - ')
const pct = (cost, price) => (cost == null || !Number(price) ? null : Math.round(((Number(price) - Number(cost)) / Number(price)) * 100))

/** The stock workplace: what is on the shelf, what was bought, and every movement. Everything can be edited or removed. */
function StockIn({ products, listings, productById, groupOf, preset }) {
  const [entry, setEntry] = useState(preset && preset !== 'new' ? { pid: preset, mode: 'add' } : null) // restock / correct one product
  const [receiving, setReceiving] = useState(preset === 'new') // a new shipment, one or more varieties
  const [editing, setEditing] = useState(null) // a purchase being edited
  // an open shipment is its own page (?shipment=id), so the phone's back gesture returns to the list
  const [params, setParams] = useSearchParams()
  const navigate = useNavigate()
  const location = useLocation()
  const shipment = Number(params.get('shipment')) || null
  const openShipment = (id) => { setParams({ tab: 'stock', shipment: id }); window.scrollTo({ top: 0 }) }
  const closeShipment = () => (location.key !== 'default' ? navigate(-1) : setParams({ tab: 'stock' }, { replace: true }))
  const [asking, setAsking] = useState(false)
  const [saved, setSaved] = useState(null)
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(null)
  const categories = useLoad(() => api('/api/catalog/categories'))
  const purchases = useLoad(() => api('/api/books/purchases'))
  const name = (pid) => productById.get(Number(pid))?.name || `Product #${pid}`
  const reloadAll = () => { listings.reload(); purchases.reload() }
  // filter shipments: all by default, or one group, then one product (its varieties included)
  const [grp, setGrp] = useState('')
  const [prod, setProd] = useState('')
  const baseOf = (pid) => productById.get(pid)?.parentId ?? pid
  const ships = purchases.data || []
  const byName = (a, b) => a.label.localeCompare(b.label)
  const groupOpts = [...new Map(ships.flatMap((v) => v.items.map((i) => groupOf(i))).map((c) => [String(c.id), { value: String(c.id), label: c.name }])).values()].sort(byName)
  const inGrp = ships.filter((v) => !grp || v.items.some((i) => String(groupOf(i).id) === grp))
  const prodOpts = [...new Map(inGrp.flatMap((v) => v.items).filter((i) => !grp || String(groupOf(i).id) === grp)
    .map((i) => [String(baseOf(i.productId)), { value: String(baseOf(i.productId)), label: name(baseOf(i.productId)) }])).values()].sort(byName)
  const shownShips = inGrp.filter((v) => !prod || v.items.some((i) => String(baseOf(i.productId)) === prod))


  const act = async (key, fn, msg) => {
    setBusy(key)
    setError(null)
    setSaved(null)
    try { await fn(); setSaved(msg); reloadAll() } catch (err) { setError(err) } finally { setBusy(null) }
  }
  const removeProduct = (l) => {
    const left = Number(l.stock) > 0 ? ` The ${qty(l.stock, l.unit)} left count as written off.` : ''
    if (!window.confirm(`Remove ${name(l.productId)} from your shop?${left} Past sales stay in your books.`)) return
    act(`l${l.id}`, () => api(`/api/listings/${l.id}`, { method: 'DELETE' }), `${name(l.productId)} removed.`)
  }
  const deletePurchase = (v) => {
    if (!window.confirm(`Delete ${shipmentName(v)} (${money(v.purchase.total)})? Its goods come off stock and its costs are removed.`)) return
    closeShipment()
    act(`p${v.purchase.id}`, () => api(`/api/books/purchases/${v.purchase.id}`, { method: 'DELETE' }), 'Shipment deleted.')
  }
  const open = purchases.data?.find((v) => v.purchase.id === shipment)

  if (shipment && !purchases.data) return null
  if (open) {
    return (
      <>
        <ShipmentDetail view={open} listings={listings.data || []} productById={productById} onBack={closeShipment} onEdit={() => setEditing(open)} onDelete={() => deletePurchase(open)} onChanged={reloadAll} />
        {editing && <PurchaseEdit view={editing} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); reloadAll() }} />}
      </>
    )
  }

  return (
    <section className="space-y-4" aria-label="Stock">
      <SectionHead title="Stock">
        <button type="button" className="btn max-sm:hidden" onClick={() => { setSaved(null); setReceiving(true) }}><Plus className="size-4" aria-hidden /> Stock</button>
      </SectionHead>
      <Fab label="Stock" onClick={() => { setSaved(null); setReceiving(true) }} />


      <Success>{saved}</Success>
      <ErrorMsg error={error} />

      {ships.length > 0 && (
        <div className="grid grid-cols-2 gap-2">
          <Picker label="Group" value={grp} onChange={(v) => { setGrp(v); setProd('') }} options={[{ value: '', label: 'All groups' }, ...groupOpts]} />
          <Picker label="Product" value={prod} onChange={setProd} options={[{ value: '', label: 'All products' }, ...prodOpts]} />
        </div>
      )}
      <ShipmentList purchases={{ ...purchases, data: purchases.data && shownShips }} productById={productById} onOpen={(v) => { setSaved(null); openShipment(v.purchase.id) }} />

      {entry && (
        <StockEntry key={`${entry.pid}-${entry.mode}`} products={products} listings={listings} productById={productById} categories={categories}
                    pid={entry.pid} initialMode={entry.mode} onClose={() => setEntry(null)}
                    onRemove={(l) => { setEntry(null); removeProduct(l) }} onRequest={() => setAsking(true)}
                    onSaved={(msg) => { setEntry(null); setSaved(msg); reloadAll() }} />
      )}
      {editing && <PurchaseEdit view={editing} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); reloadAll() }} />}
      {receiving && (
        <ReceiveShipment products={products.data} listings={listings.data} categories={categories} onRequest={() => setAsking(true)}
                         onClose={() => setReceiving(false)} onSaved={(id) => { setReceiving(false); reloadAll(); openShipment(id) }} />
      )}
      {asking && (
        <Drawer title="Request a product" onClose={() => setAsking(false)}>
          <ProductRequests categories={categories.data} />
        </Drawer>
      )}
    </section>
  )
}

/**
 * A new shipment of one product (as CBTrading's shipment form): pick the product, then add its varieties one at a time
 * with "+ Add" (হিমসাগর 20 kg, ল্যাংড়া 15 kg…). Only the quantity is needed; cost, price, expiry and photos can wait
 * and are filled in from the shipment's page. Saved as one purchase.
 */
function ReceiveShipment({ products, listings, categories, onRequest, onClose, onSaved }) {
  const [cat, setCat] = useState('')
  const [base, setBase] = useState('')
  const [lines, setLines] = useState([]) // what "+ Add" has put in the shipment
  const [d, setD] = useState(null) // the line being typed
  const [editing, setEditing] = useState(null) // { at, draft }: a line taken back from Items to change; draft = what was being typed before
  const [method, setMethod] = useState('CASH')
  const [note, setNote] = useState('')
  const [error, setError] = useState(null)
  const [addError, setAddError] = useState(null)
  const [busy, setBusy] = useState(false)
  const [sending, setSending] = useState(false) // a photo or video is uploading
  const mine = (id) => listings.find((l) => String(l.productId) === String(id))
  const withProducts = new Set(products.map((p) => p.categoryId))
  const cats = (categories.data || []).filter((c) => withProducts.has(c.id)).sort((a, b) => a.name.localeCompare(b.name))
  const inCat = products.filter((p) => String(p.categoryId) === cat && !p.parentId)
  const baseP = products.find((p) => String(p.id) === base)
  const varieties = products.filter((p) => String(p.parentId) === base)
  const detailsKey = (x) => JSON.stringify([x.description.trim(), x.ingredients.trim(), x.imageUrls, x.videoUrl])
  const nameOf = (id) => { const p = products.find((x) => String(x.id) === String(id)); return !p ? '' : baseP && p.name.startsWith(`${baseP.name} - `) ? p.name.slice(baseP.name.length + 3) : p.name }
  const line = (id) => { const l = mine(id); return { key: Math.random(), productId: String(id), qty: '', unit: l?.priceUnit || l?.unit || 'KG', recv: l?.unit || 'KG', pack: '', cost: '', price: l?.price != null ? String(Number(l.price)) : '', expiry: '', ...detailsOf(l) } }
  const reopen = (x) => { // change a line already in Items
    setEditing({ at: lines.indexOf(x), draft: d })
    setLines(lines.filter((y) => y !== x))
    setD(x)
    setAddError(null)
  }
  const choose = (v) => { setBase(v); setLines([]); setEditing(null); setAddError(null); const vs = products.filter((p) => String(p.parentId) === v); setD(line(vs.length ? vs[0].id : v)) }
  const locked = (x) => { const l = mine(x.productId); return !!l && Number(l.stock) !== 0 } // counted in its unit already
  const patch = (change) => { setD({ ...d, ...change }); setAddError(null) }
  // The next variety keeps the units already chosen (a whole shipment of crates is typed once), and the typed
  // qty/cost when only the variety changed. A variety already counted in the shop keeps its own sell unit.
  const carry = (n, from, fresh) => ({ ...n, ...(fresh ? {} : { qty: from.qty, cost: from.cost, expiry: from.expiry }),
    recv: from.recv, ...(locked(n) ? {} : { unit: from.unit, pack: from.pack }) })
  // Received by the crate, sold by the kg: everything is stored in the sell unit.
  // Custom with a fixed size (20 kg per crate): stock is converted to kg. Without one (crates weigh what they weigh):
  // stock stays in crates, the price is per kg, and each sale is weighed.
  const byWeight = (x) => x.recv !== x.unit && !(Number(x.pack) > 0)
  const factor = (x) => (x.recv === x.unit || byWeight(x) ? 1 : Number(x.pack))
  const sellQty = (x) => Math.round(Number(x.qty || 0) * factor(x) * 1000) / 1000
  const sellCost = (x) => (x.cost === '' ? null : Math.round((Number(x.cost) / factor(x)) * 100) / 100)
  const total = lines.reduce((n, x) => n + Number(x.qty || 0) * Number(x.cost || 0), 0)
  const problem = (x) => (!(Number(x.qty) > 0) ? 'Enter the quantity.' : null)

  const add = () => {
    const why = problem(d)
    if (why) return setAddError(why)
    if (editing) { // back into its place in the list; the typing that was interrupted comes back
      const next = [...lines]
      next.splice(editing.at, 0, d)
      const draft = editing.draft && !next.some((x) => x.productId === editing.draft.productId) ? editing.draft : null
      const left = varieties.filter((p) => !next.some((x) => x.productId === String(p.id)))
      setLines(next)
      setEditing(null)
      setAddError(null)
      setD(draft || (left.length ? carry(line(left[0].id), d, true) : null))
      return
    }
    const next = [...lines, d]
    const left = varieties.filter((p) => !next.some((x) => x.productId === String(p.id)))
    setLines(next)
    setAddError(null)
    // the next variety starts with the same units, so a whole shipment in crates is typed once
    setD(left.length ? carry(line(left[0].id), d, true) : null)
  }

  const submit = async (e) => {
    e.preventDefault()
    setError(null)
    // a line typed but not added yet still counts
    const typed = d && d.qty !== ''
    if (typed && problem(d)) return setAddError(problem(d))
    const all = typed ? [...lines, d] : lines
    if (!all.length) return setAddError('Enter the quantity.')
    setBusy(true)
    try {
      const res = await api('/api/books/purchases', {
        method: 'POST',
        body: {
          paymentMethod: method, note: note.trim() || null,
          items: all.map((x) => ({ productId: Number(x.productId), quantity: sellQty(x), unitCost: sellCost(x), price: x.price === '' ? null : Number(x.price), unit: byWeight(x) ? x.recv : x.unit, priceUnit: byWeight(x) ? x.unit : null, expiresOn: x.expiry || null })),
        },
      })
      // products already in the shop keep their old price unless it was changed here
      const changed = res.items.filter((i) => { const x = all.find((y) => Number(y.productId) === i.productId); return x && x.price !== '' && Number(x.price) !== Number(i.price) })
      if (changed.length) {
        await api(`/api/books/purchases/${res.purchase.id}/prices`, {
          method: 'PUT', body: changed.map((i) => ({ listingId: i.listingId, price: Number(all.find((y) => Number(y.productId) === i.productId).price) })),
        })
      }
      for (const x of all) {
        const i = res.items.find((y) => y.productId === Number(x.productId))
        if (i && detailsKey(x) !== detailsKey(detailsOf(mine(x.productId)))) {
          await api(`/api/listings/${i.listingId}/details`, { method: 'PUT', body: {
            description: x.description, ingredients: x.ingredients, imageUrls: x.imageUrls, videoUrl: x.videoUrl || null } })
        }
      }
      onSaved(res.purchase.id)
    } catch (err) { setError(err); setBusy(false) }
  }

  const repack = d && d.recv !== d.unit
  const m = d && !byWeight(d) ? pct(sellCost(d), d.price) : null // cost per crate vs price per kg: no margin to show
  const units = Object.entries(UNIT_NAMES).map(([value, label]) => ({ value, label }))
  return (
    <Drawer wide title="Add stock" onClose={onClose} footer={(
      <div className="space-y-2">
        <ErrorMsg error={error} />
        <button form="receive-form" className="btn w-full" disabled={busy || sending || !base}>{busy ? 'Saving…' : 'Add stock'}</button>
      </div>
    )}>
      <form id="receive-form" onSubmit={submit} className="divide-y divide-line" aria-label="Add stock">
        <FormSection icon={Package} title="Product">
          <div className="grid grid-cols-2 gap-2">
            <Picker label="Group" required value={cat} options={cats.map((c) => ({ value: String(c.id), label: c.name }))}
                    onChange={(v) => { setCat(v); setBase(''); setLines([]); setD(null) }} />
            <Picker label="Product" required disabled={!cat} value={base} options={inCat.map((p) => ({ value: String(p.id), label: p.name }))} onChange={choose} />
          </div>
          <button type="button" className="-mt-1 min-h-9 text-xs font-medium text-muted underline underline-offset-2 hover:text-ink" onClick={onRequest}>Product missing? Request it</button>
        </FormSection>

        {d && (
          <FormSection icon={PackagePlus} title={editing ? 'Change item' : 'Stock'}>
            {varieties.length > 0 && (
              <Picker label="Variety" value={d.productId} onChange={(v) => { setD(carry(line(v), d)); setAddError(null) }}
                      options={varieties.filter((p) => !lines.some((y) => y.productId === String(p.id)))
                        .map((p) => ({ value: String(p.id), label: nameOf(p.id), hint: mine(p.id) ? qty(mine(p.id).stock, mine(p.id).unit) : '' }))} />
            )}
            {/* Stock: what came in, in the unit it came in */}
            <div className="grid grid-cols-2 gap-2">
              <Picker label="Unit" value={d.recv} options={units} onChange={(v) => patch(locked(d) || d.recv !== d.unit ? { recv: v } : { recv: v, unit: v })} />
              <Field label="Qty" suffix={UNITS[d.recv][1]}>
                <input className="input num" type="number" inputMode="decimal" placeholder="0" min="0" step={isLoose(d.recv) ? '0.001' : '1'}
                       value={d.qty} onChange={(e) => patch({ qty: e.target.value })} onKeyDown={(e) => { if (e.key === 'Enter') { e.preventDefault(); if (varieties.length) add() } }} />
              </Field>
            </div>

            {/* Price: per unit as received (per crate), or custom (received in crates, sold by the kg) */}
            <div className="space-y-2 border-t border-line pt-3">
              <div className="flex items-center justify-between gap-2">
                <h4 className="text-sm font-semibold">Price</h4>
                {locked(d)
                  ? <span className="text-xs text-muted">Sold per {UNITS[d.unit][0]} in your shop</span>
                  : <Segmented label="Sell by" value={repack ? 'custom' : 'same'}
                               onChange={(v) => patch(v === 'same' ? { unit: d.recv, pack: '' } : { unit: d.recv === 'KG' ? 'PCS' : 'KG' })}
                               options={[['same', `Per ${UNITS[d.recv][0]}`], ['custom', 'Custom']]} />}
              </div>
              {repack && (
                <div className="grid grid-cols-2 gap-2">
                  <Picker label="Sell unit" value={d.unit} disabled={locked(d)} options={units.filter((u) => u.value !== d.recv)} onChange={(v) => patch({ unit: v })} />
                  <Field label={`${UNITS[d.unit][1]} per ${UNITS[d.recv][0]}`} suffix={UNITS[d.unit][1]}>
                    <input className="input num" type="number" inputMode="decimal" placeholder="Varies" min="0" step={isLoose(d.unit) ? '0.001' : '1'} value={d.pack} onChange={(e) => patch({ pack: e.target.value })} />
                  </Field>
                </div>
              )}
              <div className="grid grid-cols-2 gap-2">
                <Field label="Cost" prefix="৳" suffix={per(d.recv)}>
                  <input className="input num" type="number" inputMode="decimal" placeholder="0" min="0" step="0.01" value={d.cost} onChange={(e) => patch({ cost: e.target.value })} />
                </Field>
                <Field label="Price" prefix="৳" suffix={per(d.unit)}>
                  <input className="input num" type="number" inputMode="decimal" placeholder="0" min="0.01" step="0.01" value={d.price} onChange={(e) => patch({ price: e.target.value })} />
                </Field>
              </div>
              {(repack && Number(d.qty) > 0) || m != null ? (
                <p className="num text-xs text-muted">
                  {[repack && Number(d.qty) > 0 && (byWeight(d) ? `${qty(d.qty, d.recv)} on sale · weighed when sold` : `${qty(d.qty, d.recv)} = ${qty(sellQty(d), d.unit)} on sale`),
                    m != null && <span key="m" className={m < 0 ? 'font-semibold text-ink' : ''}>{m}% margin</span>]
                    .filter(Boolean).reduce((a, x, i) => (i ? [...a, ' · ', x] : [x]), [])}
                </p>
              ) : null}
            </div>

            {/* Everything else about the product: optional for now */}
            <details className="border-t border-line pt-1" open={d.expiry !== '' || d.imageUrls.length > 0 || !!d.videoUrl || !!d.description || !!d.ingredients || undefined}>
              <summary className="flex min-h-10 cursor-pointer list-none items-center gap-1 text-sm font-semibold [&::-webkit-details-marker]:hidden">More details <ChevronDown className="size-4 text-muted" aria-hidden /></summary>
              <div className="space-y-3 pb-1">
                <Field label="Expiry"><input className="input num" type="date" value={d.expiry} onChange={(e) => patch({ expiry: e.target.value })} /></Field>
                <DetailsFields value={d} onChange={(v) => { setD(v); setAddError(null) }} onBusy={setSending} onError={setAddError} />
              </div>
            </details>

            {varieties.length > 0 && (
              <button type="button" className="btn-quiet w-full" disabled={sending} onClick={add}>
                {editing ? <><Check className="size-4" aria-hidden /> Update {nameOf(d.productId)}</> : <><Plus className="size-4" aria-hidden /> Add {nameOf(d.productId)}</>}
              </button>
            )}
            <ErrorMsg error={addError} />
          </FormSection>
        )}

        {lines.length > 0 && (
          <FormSection icon={ClipboardList} title="Items" aside={<span className="num text-sm text-muted">{lines.length}{total > 0 && ` · ${money(total)}`}</span>}>
            <ul className="divide-y divide-line rounded-lg ring-1 ring-line">
              {lines.map((x) => (
                <li key={x.key} className="flex items-center gap-1 pr-1">
                  <button type="button" onClick={() => reopen(x)} aria-label={`Change ${nameOf(x.productId)}`}
                          className="flex min-h-12 min-w-0 flex-1 items-center gap-2 rounded-lg py-1 pl-3 text-left hover:bg-brand-50">
                    <span className="min-w-0 flex-1">
                      <span className="block truncate text-sm font-medium">{nameOf(x.productId)}</span>
                      {(() => {
                        const said = [x.cost !== '' && `cost ${money(x.cost)}${per(x.recv)}`, x.price !== '' && `sell ${money(x.price)}${per(x.unit)}`, x.expiry && expiryText(x.expiry),
                          x.imageUrls.length > 0 && `${x.imageUrls.length} ${x.imageUrls.length === 1 ? 'photo' : 'photos'}`, x.videoUrl && 'video'].filter(Boolean)
                        return said.length > 0 && <span className="num block truncate text-xs text-muted">{said.join(' · ')}</span>
                      })()}
                    </span>
                    <span className="num shrink-0 text-sm font-semibold">{qty(x.qty, x.recv)}</span>
                    <Pencil className="size-3.5 shrink-0 text-muted" aria-hidden />
                  </button>
                  <button type="button" className="inline-flex size-10 shrink-0 items-center justify-center rounded-lg text-muted hover:bg-brand-50 hover:text-ink"
                          aria-label={`Remove ${nameOf(x.productId)}`}
                          onClick={() => { setLines(lines.filter((y) => y !== x)); if (!d) setD({ ...line(x.productId), recv: x.recv, unit: x.unit, pack: x.pack }) }}><X className="size-4" aria-hidden /></button>
                </li>
              ))}
            </ul>
          </FormSection>
        )}

        {[...lines, ...(d ? [d] : [])].some((x) => x.cost !== '') && (
          <FormSection icon={Banknote} title="Payment">
            <div className="grid grid-cols-2 gap-2">
              <Picker label="Paid by" value={method} onChange={setMethod} options={METHODS.map(([value, label]) => ({ value, label }))} />
              <Field label="Note"><input className="input" maxLength={200} autoComplete="off" placeholder="Invoice no…" value={note} onChange={(e) => setNote(e.target.value)} /></Field>
            </div>
          </FormSection>
        )}
      </form>
    </Drawer>
  )
}

/** How much of a shipment's goods customers have bought, by cost. Oldest goods sell first. */
const soldShare = (v) => {
  const w = v.items.every((i) => i.unitCost != null) ? (i) => Number(i.unitCost) : () => 1 // by quantity while a cost is missing
  const bought = v.items.reduce((n, i) => n + Number(i.quantity) * w(i), 0)
  const sold = v.items.reduce((n, i) => n + Math.min(Number(i.sold), Number(i.quantity)) * w(i), 0)
  return bought ? Math.round((sold / bought) * 100) : 0
}

/** Every shipment of stock as a photo tile, newest first; a tap opens it. */
function ShipmentList({ purchases, productById, onOpen }) {
  return (
    <div className="space-y-3">
      <ErrorMsg error={purchases.error} />
      {purchases.data && purchases.data.length === 0 && <div className="panel"><Empty icon={ReceiptText} title="No shipments yet" /></div>}
      <ul className="grid grid-cols-2 gap-2.5 sm:grid-cols-3 lg:grid-cols-4">
        {(purchases.data || []).map((v) => {
          const costs = v.costs.reduce((n, c) => n + Number(c.amount), 0)
          const sold = soldShare(v)
          return (
            <li key={v.purchase.id}>
              <button type="button" onClick={() => onOpen(v)} className="block w-full overflow-hidden rounded-xl bg-white text-left ring-1 ring-line transition-shadow hover:shadow-[0_6px_20px_rgb(0_0_0/0.10)]">
                <span className="relative block aspect-[4/3] bg-white">
                  <ProductImage src={shipmentImage(v, productById)} className="size-full" />
                </span>
                <span className="block border-t border-line p-2.5">
                  <span className="block truncate text-sm font-medium">{shipmentName(v)}</span>
                  <span className="block truncate text-xs text-muted">{v.items.map((i) => varietyOf(i.productName) || qty(i.quantity, i.unit)).join(', ')}</span>
                  <span className="num mt-1 flex items-baseline justify-between gap-2">
                    <span className="text-sm font-semibold">{money(Number(v.purchase.total) + costs)}</span>
                    <span className="text-xs text-muted">{sold}% sold</span>
                  </span>
                </span>
              </button>
            </li>
          )
        })}
      </ul>
    </div>
  )
}

/** One shipment: what it cost with its extra costs, what it is worth at today's prices, and everything that can change it. */
function ShipmentDetail({ view: v, listings, productById, onBack, onEdit, onDelete, onChanged }) {
  const [sheet, setSheet] = useState(null) // 'menu' | 'cost' | 'prices'
  const [item, setItem] = useState(null) // the product line being filled in
  const goods = Number(v.purchase.total)
  const extra = v.costs.reduce((n, c) => n + Number(c.amount), 0)
  const worth = v.items.reduce((n, i) => n + (i.priceUnit ? 0 : Number(i.quantity) * Number(i.price)), 0) // goods sold by weight have no worth until weighed
  const sales = v.items.reduce((n, i) => n + Number(i.revenue), 0)
  // what its sold goods earned over what they cost, less the shipment's own extra costs
  const profit = sales - v.items.reduce((n, i) => n + Number(i.sold) * Number(i.unitCost), 0) - extra

  return (
    <section aria-labelledby="shipment-title" className="space-y-4">
      {/* the goods' photos fill the header; the shipment's name and bill sit on a dark band over them */}
      <header className="relative h-52 bg-white ring-line max-sm:-mx-3 sm:h-60 sm:rounded-xl sm:ring-1">
        <ProductImage src={shipmentImage(v, productById)} loading="eager" className="size-full sm:rounded-xl" />
        <button type="button" onClick={onBack} aria-label="Back to shipments"
                className="absolute top-2 left-2 inline-flex size-10 items-center justify-center rounded-full bg-white/95 shadow-[0_1px_4px_rgb(0_0_0/0.2)] hover:bg-white">
          <ArrowLeft className="size-5" aria-hidden />
        </button>
        <button type="button" onClick={() => setSheet(sheet === 'menu' ? null : 'menu')} aria-label="Shipment actions" aria-haspopup="menu" aria-expanded={sheet === 'menu'}
                className="absolute top-2 right-2 inline-flex size-10 items-center justify-center rounded-full bg-white/95 shadow-[0_1px_4px_rgb(0_0_0/0.2)] hover:bg-white">
          <MoreVertical className="size-5" aria-hidden />
        </button>
        {sheet === 'menu' && (
          <>
            <button type="button" className="fixed inset-0 z-20 cursor-default" aria-label="Close menu" tabIndex={-1} onClick={() => setSheet(null)} />
            <ul role="menu" aria-label="Shipment actions" onKeyDown={(e) => e.key === 'Escape' && setSheet(null)}
                className="absolute top-14 right-2 z-30 w-48 rounded-xl bg-white p-1 shadow-[0_8px_24px_rgb(0_0_0/0.18)] ring-1 ring-line">
              {[[Plus, 'Add cost', () => setSheet('cost')], [Banknote, 'Change prices', () => setSheet('prices')],
                [Pencil, 'Edit', () => { setSheet(null); onEdit() }], [Trash2, 'Delete', () => { setSheet(null); onDelete() }]].map(([Icon, label, go], n) => (
                <li key={label} role="none">
                  <button type="button" role="menuitem" autoFocus={n === 0} onClick={go}
                          className="flex min-h-10 w-full items-center gap-2.5 rounded-lg px-3 text-left text-sm font-medium hover:bg-brand-50 focus-visible:bg-brand-50">
                    <Icon className="size-4 text-muted" aria-hidden /> {label}
                  </button>
                </li>
              ))}
            </ul>
          </>
        )}
        <div className="absolute inset-x-0 bottom-0 flex items-end gap-3 bg-black/70 px-4 py-2.5 text-white sm:rounded-b-xl">
          <div className="min-w-0 flex-1">
            <h1 id="shipment-title" className="truncate text-base font-semibold">{shipmentName(v)}</h1>
            <p className="num truncate text-xs text-white/75">{fmtDate(v.purchase.createdAt)} · {METHOD_LABEL[v.purchase.paymentMethod]}{v.purchase.note && ` · ${v.purchase.note}`}</p>
          </div>
          <p className="num shrink-0 text-lg font-semibold">{money(goods + extra)}</p>
        </div>
      </header>
      <div className="space-y-4">
        <dl className="grid grid-cols-2 gap-2 sm:grid-cols-4">
          {[['Cost', goods + extra, extra ? `${money(extra)} extra` : null], ['Worth', worth], ['Sales', sales, `${soldShare(v)}% sold`], ['Profit', profit]].map(([k, n, hint]) => (
            <div key={k} className="rounded-lg bg-white px-3 py-2 ring-1 ring-line">
              <dt className="text-xs text-muted">{k}</dt>
              <dd className="num text-sm font-semibold">{money(n)}{hint && <span className="ml-1.5 text-xs font-normal text-muted">{hint}</span>}</dd>
            </div>
          ))}
        </dl>

        <section aria-label="Products" className="space-y-1.5">
          <h3 className="text-sm font-semibold">Products <span className="num font-normal text-muted">{v.items.length}</span></h3>
          <ul className="divide-y divide-line rounded-lg bg-white ring-1 ring-line">
            {v.items.map((i) => {
              const m = i.priceUnit ? null : pct(i.unitCost, i.price)
              return (
                <li key={i.id}>
                 <button type="button" onClick={() => setItem(i)} aria-label={`Edit ${i.productName}`} className="flex w-full items-center gap-3 p-2.5 text-left hover:bg-brand-50">
                  <span className="min-w-0 flex-1">
                    <span className="block truncate text-sm font-medium">{varietyOf(i.productName) || i.productName}</span>
                    <span className="num block truncate text-xs text-muted">{qty(i.quantity, i.unit)}{i.unitCost != null && ` × ${money(i.unitCost)}`}{i.price != null && ` · sell ${money(i.price)}${per(i.priceUnit || i.unit)}`}{m != null && ` · ${m}%`}</span>
                    {(i.unitCost == null || i.price == null) && <span className="block text-xs font-semibold">{[i.unitCost == null && 'Add cost', i.price == null && 'Add price'].filter(Boolean).join(' · ')}</span>}
                    <span className="num block text-xs text-muted">{qty(i.remaining, i.unit)} left · {qty(i.sold, i.unit)} sold</span>
                    {i.expiresOn && <span className={`num block text-xs ${Number(i.remaining) > 0 && daysLeft(i.expiresOn) <= EXPIRY_SOON ? 'font-semibold' : 'text-muted'}`}>{expiryText(i.expiresOn)}</span>}
                  </span>
                  {i.unitCost != null && <span className="num shrink-0 text-sm font-semibold">{money(Number(i.quantity) * Number(i.unitCost))}</span>}
                  <ChevronRight className="size-4 shrink-0 text-muted" aria-hidden />
                 </button>
                </li>
              )
            })}
          </ul>
        </section>

      </div>
      {item && <ShipmentProduct view={v} item={item} listing={listings.find((l) => l.id === item.listingId)} onClose={() => setItem(null)} onSaved={() => { setItem(null); onChanged() }} />}
      {sheet === 'cost' && <ShipmentCost view={v} onClose={() => setSheet(null)} onSaved={() => { setSheet(null); onChanged() }} />}
      {sheet === 'prices' && <ShipmentPrices view={v} onClose={() => setSheet(null)} onSaved={() => { setSheet(null); onChanged() }} />}
    </section>
  )
}

const COST_KINDS = ['TRANSPORT', 'PACKAGING', 'SALARY', 'OTHER']

/** A cost paid for this shipment. It is also an expense in the accounts. */
function ShipmentCost({ view, onClose, onSaved }) {
  const [category, setCategory] = useState('TRANSPORT')
  const [amount, setAmount] = useState('')
  const [method, setMethod] = useState('CASH')
  const [note, setNote] = useState('')
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)
  const submit = async (e) => {
    e.preventDefault()
    setBusy(true)
    setError(null)
    try {
      await api(`/api/books/purchases/${view.purchase.id}/costs`, { method: 'POST', body: { category, amount: Number(amount), paymentMethod: method, note: note.trim() || null } })
      onSaved()
    } catch (err) { setError(err); setBusy(false) }
  }
  return (
    <Drawer title="Add cost" onClose={onClose} footer={(
      <div className="space-y-2">
        <ErrorMsg error={error} />
        <button form="shipment-cost" className="btn w-full" disabled={busy}>{busy ? 'Saving…' : 'Add cost'}</button>
      </div>
    )}>
      <form id="shipment-cost" onSubmit={submit} className="space-y-3">
        <Segmented label="Cost type" value={category} onChange={setCategory} options={COST_KINDS.map((k) => [k, k === 'SALARY' ? 'Labour' : EXPENSE[k]])} />
        <div className="grid grid-cols-2 gap-2">
          <Field label="Amount" prefix="৳">
            <input className="input num" type="number" inputMode="decimal" min="0.01" step="0.01" required autoFocus value={amount} onChange={(e) => setAmount(e.target.value)} />
          </Field>
          <Picker label="Paid by" value={method} onChange={setMethod} options={METHODS.map(([value, label]) => ({ value, label }))} />
        </div>
        <Field label="Note"><input className="input" maxLength={200} autoComplete="off" value={note} onChange={(e) => setNote(e.target.value)} /></Field>
      </form>
    </Drawer>
  )
}

/** New selling prices for the shipment's products, with the margin on what this shipment cost. */
function ShipmentPrices({ view, onClose, onSaved }) {
  const [prices, setPrices] = useState(() => Object.fromEntries(view.items.map((i) => [i.listingId, i.price == null ? '' : String(Number(i.price))])))
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)
  const items = view.items.filter((i, n, all) => all.findIndex((x) => x.listingId === i.listingId) === n)
  const submit = async (e) => {
    e.preventDefault()
    setBusy(true)
    setError(null)
    try {
      await api(`/api/books/purchases/${view.purchase.id}/prices`, { method: 'PUT', body: items.map((i) => ({ listingId: i.listingId, price: Number(prices[i.listingId]) })) })
      onSaved()
    } catch (err) { setError(err); setBusy(false) }
  }
  return (
    <Drawer title="Selling prices" onClose={onClose} footer={(
      <div className="space-y-2">
        <ErrorMsg error={error} />
        <button form="shipment-prices" className="btn w-full" disabled={busy}>{busy ? 'Saving…' : 'Save prices'}</button>
      </div>
    )}>
      <form id="shipment-prices" onSubmit={submit} className="space-y-3">
        {items.map((i) => {
          const m = i.priceUnit ? null : pct(i.unitCost, prices[i.listingId])
          return (
            <div key={i.listingId} className="flex items-end gap-3">
              <ProductImage src={i.imageUrl} small className="mb-0.5 size-10 shrink-0 rounded-lg" />
              <div className="min-w-0 flex-1">
                <p className="truncate text-sm font-medium">{i.productName}</p>
                <p className="num text-xs text-muted">{i.unitCost == null ? 'No cost' : `cost ${money(i.unitCost)}${per(i.unit)}`}{m != null && <> · <span className={m < 0 ? 'font-semibold text-ink' : ''}>{m}% margin</span></>}</p>
              </div>
              <div className="w-36 shrink-0">
                <Field label="Price" prefix="৳" suffix={per(i.priceUnit || i.unit)}>
                  <input className="input num" type="number" inputMode="decimal" min="0.01" step="0.01" required value={prices[i.listingId]} onChange={(e) => setPrices({ ...prices, [i.listingId]: e.target.value })} />
                </Field>
              </div>
            </div>
          )
        })}
      </form>
    </Drawer>
  )
}

/** Change what a purchase says: quantities, costs, how it was paid. Stock and average cost follow. */
function PurchaseEdit({ view, onClose, onSaved }) {
  const [lines, setLines] = useState(view.items.map((i) => ({ ...i, quantity: String(Number(i.quantity)), unitCost: i.unitCost == null ? '' : String(Number(i.unitCost)), expiresOn: i.expiresOn || '' })))
  const [method, setMethod] = useState(view.purchase.paymentMethod)
  const [note, setNote] = useState(view.purchase.note || '')
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)
  const total = lines.reduce((n, i) => n + Number(i.quantity || 0) * Number(i.unitCost || 0), 0)
  const set = (id, k, v) => setLines(lines.map((i) => (i.id === id ? { ...i, [k]: v } : i)))
  const submit = async (e) => {
    e.preventDefault()
    setBusy(true)
    setError(null)
    try {
      await api(`/api/books/purchases/${view.purchase.id}`, {
        method: 'PUT',
        body: { paymentMethod: method, note: note.trim() || null, items: lines.map((i) => ({ id: i.id, quantity: Number(i.quantity), unitCost: i.unitCost === '' ? null : Number(i.unitCost), expiresOn: i.expiresOn || null })) },
      })
      onSaved()
    } catch (err) { setError(err) } finally { setBusy(false) }
  }
  return (
    <Drawer title={`Edit ${shipmentName(view)}`} onClose={onClose} footer={(
      <div className="space-y-2">
        <div className="flex items-baseline justify-between"><span className="text-sm text-muted">Total</span><span className="num text-lg font-semibold">{money(total)}</span></div>
        <ErrorMsg error={error} />
        <button form="purchase-edit" className="btn w-full" disabled={busy}>{busy ? 'Saving…' : 'Save'}</button>
      </div>
    )}>
      <form id="purchase-edit" onSubmit={submit} className="divide-y divide-line">
        <FormSection icon={Package} title="Products">
          {lines.map((i) => (
            <div key={i.id} className="space-y-1">
              <p className="truncate text-sm font-medium">{i.productName}</p>
              <div className="grid grid-cols-2 gap-2">
                <Field label="Qty" suffix={UNITS[i.unit][1]}>
                  <input className="input num" type="number" inputMode="decimal" min="0" step={isLoose(i.unit) ? '0.001' : '1'} required value={i.quantity} onChange={(e) => set(i.id, 'quantity', e.target.value)} />
                </Field>
                <Field label="Cost" prefix="৳" suffix={per(i.unit)}>
                  <input className="input num" type="number" inputMode="decimal" placeholder="0" min="0" step="0.01" value={i.unitCost} onChange={(e) => set(i.id, 'unitCost', e.target.value)} />
                </Field>
                <div className="col-span-2">
                  <Field label="Expiry"><input className="input num" type="date" value={i.expiresOn} onChange={(e) => set(i.id, 'expiresOn', e.target.value)} /></Field>
                </div>
              </div>
            </div>
          ))}
        </FormSection>
        <FormSection icon={Banknote} title="Payment">
          <div className="grid grid-cols-2 gap-2">
            <Picker label="Paid by" value={method} onChange={setMethod} options={METHODS.map(([value, label]) => ({ value, label }))} />
            <Field label="Note"><input className="input" maxLength={200} autoComplete="off" value={note} onChange={(e) => setNote(e.target.value)} /></Field>
          </div>
        </FormSection>
      </form>
    </Drawer>
  )
}

/** The seller's own photos (up to 6), one video, description and ingredients for a product. onBusy(true) while a file uploads. */
function DetailsFields({ value: det, onChange: setDet, onBusy, onError }) {
  const [sending, setSending] = useState(null) // 'photo' | 'video'
  const latest = useRef(det) // what is typed while a file is still uploading
  latest.current = det
  const addFile = (kind) => async (e) => {
    const file = e.target.files[0]
    e.target.value = ''
    if (!file) return
    onError(null)
    setSending(kind)
    onBusy(true)
    try {
      const url = await upload(file)
      latest.current = kind === 'video' ? { ...latest.current, videoUrl: url } : { ...latest.current, imageUrls: [...latest.current.imageUrls, url] }
      setDet(latest.current)
    } catch (err) { onError(err) } finally { setSending(null); onBusy(false) }
  }
  return (
    <>
      <ul className="grid grid-cols-4 gap-2" aria-label="Photos">
        {det.imageUrls.map((url, n) => (
          <li key={url} className="relative">
            <ProductImage src={url} alt={`Photo ${n + 1}`} className="aspect-square w-full rounded-lg ring-1 ring-line" />
            <button type="button" aria-label={`Remove photo ${n + 1}`} onClick={() => setDet({ ...det, imageUrls: det.imageUrls.filter((u) => u !== url) })}
                    className="absolute -top-2 -right-2 inline-flex size-10 items-center justify-center">
              <span className="grid size-6 place-items-center rounded-full bg-ink text-white"><X className="size-3.5" aria-hidden /></span>
            </button>
          </li>
        ))}
        {det.imageUrls.length < 6 && (
          <li>
            <label className={`flex aspect-square w-full cursor-pointer flex-col items-center justify-center gap-1 rounded-lg border border-dashed border-line text-xs font-medium text-muted hover:bg-brand-50 hover:text-ink focus-within:ring-2 focus-within:ring-brand-700/30 ${sending ? 'pointer-events-none opacity-50' : ''}`}>
              <ImagePlus className="size-5" aria-hidden />
              {sending === 'photo' ? 'Sending…' : 'Photo'}
              <input type="file" accept="image/jpeg,image/png,image/webp" className="sr-only" disabled={!!sending} onChange={addFile('photo')} />
            </label>
          </li>
        )}
      </ul>
      {det.videoUrl ? (
        <div className="space-y-1">
          <video src={det.videoUrl} controls preload="metadata" className="max-h-56 w-full rounded-lg bg-ink" aria-label="Product video" />
          <button type="button" className="btn-danger" onClick={() => setDet({ ...det, videoUrl: '' })}><Trash2 className="size-4" aria-hidden /> Remove video</button>
        </div>
      ) : (
        <label className={`btn-quiet w-full cursor-pointer border-dashed focus-within:ring-2 focus-within:ring-brand-700/30 ${sending ? 'pointer-events-none opacity-50' : ''}`}>
          <Video className="size-4" aria-hidden /> {sending === 'video' ? 'Sending…' : 'Video'}
          <input type="file" accept="video/mp4,video/webm" className="sr-only" disabled={!!sending} onChange={addFile('video')} />
        </label>
      )}
      <Field label="Description">
        <textarea className="input" rows={3} maxLength={2000} value={det.description} onChange={(e) => setDet({ ...det, description: e.target.value })} />
      </Field>
      <Field label="Ingredients">
        <textarea className="input" rows={2} maxLength={2000} value={det.ingredients} onChange={(e) => setDet({ ...det, ingredients: e.target.value })} />
      </Field>
    </>
  )
}
const detailsOf = (l) => ({ description: l?.description || '', ingredients: l?.ingredients || '', imageUrls: l?.imageUrls || [], videoUrl: l?.videoUrl || '' })

/**
 * One product of a shipment, opened from the shipment page: everything that was left for later.
 * Cost and expiry belong to this shipment's goods; price, photos, video and text belong to the product in the shop.
 */
function ShipmentProduct({ view, item: i, listing, onClose, onSaved }) {
  const [amount, setAmount] = useState(String(Number(i.quantity)))
  const [cost, setCost] = useState(i.unitCost == null ? '' : String(Number(i.unitCost)))
  const [price, setPrice] = useState(i.price == null ? '' : String(Number(i.price)))
  const [expiry, setExpiry] = useState(i.expiresOn || '')
  const [unit, setUnit] = useState(i.unit) // sell unit; defaults to the unit the stock was received in
  const [pack, setPack] = useState('') // new units in one old unit, when the sell unit changes
  const [det, setDet] = useState(() => detailsOf(listing))
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)
  const [sending, setSending] = useState(false)
  const converting = unit !== i.unit
  const m = pct(cost === '' || (converting && !(Number(pack) > 0)) ? null : converting ? Number(cost) / Number(pack) : cost, price)
  const submit = async (e) => {
    e.preventDefault()
    setBusy(true)
    setError(null)
    try {
      const id = view.purchase.id
      if (Number(amount) !== Number(i.quantity) || (cost !== '' && Number(cost) !== Number(i.unitCost ?? NaN)) || expiry !== (i.expiresOn || '')) {
        await api(`/api/books/purchases/${id}`, { method: 'PUT', body: {
          paymentMethod: view.purchase.paymentMethod, note: view.purchase.note,
          items: [{ id: i.id, quantity: Number(amount), unitCost: cost === '' ? null : Number(cost), expiresOn: expiry || null }],
        } })
      }
      if (converting) {
        // the whole product is recounted in the new unit (10 crates of 20 kg → 200 kg) and priced per new unit
        await api(`/api/listings/${i.listingId}/unit`, { method: 'POST', body: { unit, perOld: Number(pack), price: Number(price) } })
      } else if (price !== '' && Number(price) !== Number(i.price ?? NaN)) {
        await api(`/api/books/purchases/${id}/prices`, { method: 'PUT', body: [{ listingId: i.listingId, price: Number(price) }] })
      }
      await api(`/api/listings/${i.listingId}/details`, { method: 'PUT', body: { ...det, videoUrl: det.videoUrl || null } })
      onSaved()
    } catch (err) { setError(err); setBusy(false) }
  }
  return (
    <Drawer title={i.productName} onClose={onClose} footer={(
      <div className="space-y-2">
        <ErrorMsg error={error} />
        <button form="shipment-product" className="btn w-full" disabled={busy || sending}>{busy ? 'Saving…' : 'Save'}</button>
      </div>
    )}>
      <form id="shipment-product" onSubmit={submit} className="divide-y divide-line">
        <FormSection icon={Banknote} title="Cost and price" aside={m != null && <span className="num text-xs text-muted">{m}% margin</span>}>
          <div className="grid grid-cols-2 gap-2">
            <div className="col-span-2">
              <Field label="Qty" suffix={UNITS[i.unit][1]} hint={Number(i.sold) > 0 ? `${qty(i.sold, i.unit)} already sold; it can't go below that.` : undefined}>
                <input className="input num" type="number" inputMode="decimal" required min={Number(i.sold) > 0 ? Number(i.sold) : isLoose(i.unit) ? '0.001' : '1'} step={isLoose(i.unit) ? '0.001' : '1'}
                       value={amount} onChange={(e) => setAmount(e.target.value)} />
              </Field>
            </div>
            <Picker label="Sell unit" value={unit} options={Object.entries(UNIT_NAMES).map(([value, label]) => ({ value, label }))}
                    onChange={(v) => { setUnit(v); setPack(''); setPrice(v === i.unit && i.price != null ? String(Number(i.price)) : '') }} />
            <Field label="Price" prefix="৳" suffix={per(unit === i.unit && i.priceUnit ? i.priceUnit : unit)}>
              <input className="input num" type="number" inputMode="decimal" placeholder="0" min="0.01" step="0.01" required={converting} value={price} onChange={(e) => setPrice(e.target.value)} />
            </Field>
            {converting && (
              <div className="col-span-2">
                <Field label={`${UNITS[unit][0]} per ${UNITS[i.unit][0]}`} suffix={UNITS[unit][0]}>
                  <input className="input num" type="number" inputMode="decimal" placeholder="0" min="0.001" step="0.001" required value={pack} onChange={(e) => setPack(e.target.value)} />
                </Field>
              </div>
            )}
            <Field label="Cost" prefix="৳" suffix={per(i.unit)}>
              <input className="input num" type="number" inputMode="decimal" placeholder="0" min="0" step="0.01" value={cost} onChange={(e) => setCost(e.target.value)} />
            </Field>
            <Field label="Expiry"><input className="input num" type="date" value={expiry} onChange={(e) => setExpiry(e.target.value)} /></Field>
          </div>
        </FormSection>
        <FormSection icon={ImagePlus} title="Details">
          <DetailsFields value={det} onChange={setDet} onBusy={setSending} onError={setError} />
        </FormSection>
      </form>
    </Drawer>
  )
}

/** Receive goods (a purchase: stock up, cost averages in, money out) or correct a product's count, price and settings. */
function StockEntry({ products, listings, productById, categories, pid, initialMode, onClose, onSaved, onRemove, onRequest }) {
  const mine = (id) => listings.data.find((l) => String(l.productId) === String(id))
  const blank = (id) => {
    const l = mine(id)
    return {
      productId: String(id || ''), qty: '', unit: l?.unit || 'PCS', recv: l?.unit || 'PCS', pack: '', price: l?.price ?? '', costPrice: '',
      reorderLevel: l?.reorderLevel ?? '', note: '', sourceNote: l?.sourceNote || '', active: l && l.price != null ? l.active : true, method: 'CASH', expiry: '',
    }
  }
  const [form, setForm] = useState(() => {
    const f = blank(pid)
    const l = mine(pid)
    return initialMode === 'set' && l ? { ...f, qty: String(Number(l.stock)), costPrice: l.costPrice ?? '' } : f
  })
  const [det, setDet] = useState(() => detailsOf(mine(pid)))
  const [sending, setSending] = useState(false) // a photo or video is uploading
  const [mode, setMode] = useState(initialMode)
  const presetP = products.data.find((p) => String(p.id) === String(pid))
  const [cat, setCat] = useState(String(presetP?.categoryId || ''))
  const [base, setBase] = useState(String(presetP?.parentId || presetP?.id || '')) // the product; form.productId may be one of its varieties
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)

  const set = (k) => (e) => setForm({ ...form, [k]: e.target.type === 'checkbox' ? e.target.checked : e.target.value })
  const pick = (id) => { setError(null); setMode('add'); setForm(blank(id)); setDet(detailsOf(mine(id))) }
  const switchMode = (m) => {
    const l = mine(form.productId)
    setMode(m)
    setForm({ ...form, qty: m === 'set' && l ? String(Number(l.stock)) : '', costPrice: m === 'set' && l ? l.costPrice ?? '' : '' })
  }
  const current = mine(form.productId)
  const adding = !current || mode === 'add'
  const repack = adding && form.recv !== form.unit // bought by the crate, sold by the kg
  const factor = repack ? Number(form.pack || 0) : 1 // sell units in one received unit
  const amount = Number(form.qty || 0) * factor // always in the sell unit
  const unitCost = form.costPrice === '' || !factor ? null : Number(form.costPrice) / factor
  const cost2 = unitCost == null ? null : Math.round(unitCost * 100) / 100
  const after = adding ? Number(current?.stock || 0) + amount : amount
  const unitLocked = current && Number(current.stock) !== 0
  // Edit: stock counted in crates can be recounted in kg (10 crates of 20 kg → 200 kg); the price is then given per kg.
  const converting = !adding && unitLocked && form.unit !== current.unit
  const per1 = Number(form.pack || 0)
  const step = isLoose(form.unit) ? '0.001' : '1'
  const bill = adding && amount > 0 && cost2 != null ? Math.round(amount * cost2 * 100) / 100 : 0
  const m = current?.priceUnit && form.unit === current.unit ? null : converting ? pct(per1 > 0 && current.costPrice != null ? Number(current.costPrice) / per1 : null, form.price) : pct(adding && cost2 != null && current?.costPrice != null && amount > 0
    ? (Number(current.stock) * Number(current.costPrice) + amount * cost2) / (Number(current.stock) + amount) : (cost2 ?? current?.costPrice), form.price)
  const name = productById.get(Number(form.productId))?.name

  // only categories that have products, A–Z; then that category's products
  const withProducts = new Set(products.data.map((p) => p.categoryId))
  const cats = (categories.data || []).filter((c) => withProducts.has(c.id)).sort((a, b) => a.name.localeCompare(b.name))
  const inCat = products.data.filter((p) => String(p.categoryId) === cat && !p.parentId)
  const baseP = products.data.find((p) => String(p.id) === base)
  const varieties = products.data.filter((p) => String(p.parentId) === base)
  const shortName = (p) => (baseP && p.name.startsWith(`${baseP.name} - `) ? p.name.slice(baseP.name.length + 3) : p.name)
  const stockNote = (id) => { const l = mine(id); return l ? qty(l.stock, l.unit) : '' }

  const submit = async (e) => {
    e.preventDefault()
    setError(null)
    setBusy(true)
    try {
      const note = [repack && amount > 0 && `${qty(form.qty, form.recv)} × ${qty(form.pack, form.unit)}`, form.note.trim()].filter(Boolean).join(' · ') || null
      const settings = {
        productId: Number(form.productId), unit: form.unit, price: Number(form.price),
        reorderLevel: form.reorderLevel === '' ? null : Number(form.reorderLevel), sourceNote: form.sourceNote, active: form.active,
      }
      if (converting) {
        const res = await api(`/api/listings/${current.id}/unit`, { method: 'POST', body: { unit: form.unit, perOld: per1, price: Number(form.price) } })
        await api('/api/listings', { method: 'PUT', body: { ...settings, reorderLevel: res.reorderLevel } })
        await api(`/api/listings/${res.id}/details`, { method: 'PUT', body: { ...det, videoUrl: det.videoUrl || null } })
        onSaved(`${name}: ${qty(res.stock, res.unit)} in stock.`)
      } else if (!adding) {
        const res = await api('/api/listings', { method: 'PUT', body: { ...settings, stock: amount, costPrice: cost2, note } })
        await api(`/api/listings/${res.id}/details`, { method: 'PUT', body: { ...det, videoUrl: det.videoUrl || null } })
        onSaved(`${name}: ${qty(res.stock, res.unit)} in stock.`)
      } else {
        // Settings first (adds the product to the shop if it's new), then the goods arrive as a purchase: stock up, cost averages in, money out.
        await api('/api/listings', { method: 'PUT', body: settings })
        if (amount > 0) {
          await api('/api/books/purchases', {
            method: 'POST',
            body: { items: [{ productId: Number(form.productId), quantity: amount, unitCost: cost2, expiresOn: form.expiry || null }], paymentMethod: form.method, note },
          })
        }
        onSaved(amount > 0 ? `${name}: received ${qty(amount, form.unit)} for ${money(bill)}.` : `${name} saved.`)
      }
    } catch (err) {
      setError(err)
    } finally {
      setBusy(false)
    }
  }

  return (
    <Drawer title={adding ? 'Receive stock' : `Edit ${name || 'product'}`} onClose={onClose} footer={(
      <div className="space-y-2">
        {form.productId && (
          <dl className="flex flex-wrap gap-x-4 gap-y-0.5 text-xs text-muted">
            {!converting && <div className="flex gap-1"><dt>Stock</dt><dd className="num font-semibold text-ink">{qty(current?.stock || 0, form.unit)} → {qty(after, form.unit)}</dd></div>}
            {bill > 0 && <div className="flex gap-1"><dt>Bill</dt><dd className="num font-semibold text-ink">{money(bill)}</dd></div>}
            {m != null && <div className="flex gap-1"><dt>Margin</dt><dd className="num font-semibold text-ink">{m}%</dd></div>}
          </dl>
        )}
        <ErrorMsg error={error} />
        <button form="stock-form" className="btn w-full" disabled={busy || sending}>
          {busy ? 'Saving…' : !adding ? 'Save' : amount > 0 ? `Receive ${qty(amount, form.unit)}` : current ? 'Save changes' : 'Add to stock'}
        </button>
      </div>
    )}>
      <form id="stock-form" onSubmit={submit} className="divide-y divide-line" aria-label="Stock entry">
        <FormSection icon={Package} title="Product"
                     aside={current && <Segmented label="Entry type" value={mode} onChange={switchMode} options={[['add', 'Receive'], ['set', 'Edit']]} />}>
          <div className="grid grid-cols-2 gap-2">
            <Picker label="Group" required value={cat} options={cats.map((c) => ({ value: String(c.id), label: c.name }))}
                    onChange={(v) => { setCat(v); setBase(''); pick('') }} />
            <Picker label="Product" required disabled={!cat} value={base}
                    options={inCat.map((p) => ({ value: String(p.id), label: p.name, hint: stockNote(p.id) }))}
                    onChange={(v) => { setBase(v); pick(v) }} />
          </div>
          {!current && <button type="button" className="-mt-1 min-h-9 text-xs font-medium text-muted underline underline-offset-2 hover:text-ink" onClick={onRequest}>Product missing? Request it</button>}
          {varieties.length > 0 && (
            <Picker label="Variety" value={form.productId} onChange={pick}
                    options={[{ value: base, label: 'Any', hint: stockNote(base) }, ...varieties.map((p) => ({ value: String(p.id), label: shortName(p), hint: stockNote(p.id) }))]} />
          )}
        </FormSection>

        {!converting && <FormSection icon={PackagePlus} title={adding ? 'Received' : 'Count'}>
          <div className="grid grid-cols-2 gap-2">
            <Field label={adding ? 'Qty' : 'Count'} suffix={UNITS[adding ? form.recv : form.unit][1]}>
              <input className="input num" type="number" inputMode="decimal" placeholder="0" step={isLoose(adding ? form.recv : form.unit) ? '0.001' : '1'} min={adding && !current ? step : 0}
                     required={!current || !adding} value={form.qty} onChange={set('qty')} />
            </Field>
            {adding
              ? <Picker label="Unit" value={form.recv} onChange={(v) => setForm({ ...form, recv: v, costPrice: '' })} options={Object.entries(UNIT_NAMES).map(([value, label]) => ({ value, label }))} />
              : <Field label="Avg cost" prefix="৳" suffix={per(form.unit)}>
                  <input className="input num" type="number" inputMode="decimal" placeholder="0" min="0" step="0.01" value={form.costPrice} onChange={set('costPrice')} />
                </Field>}
            {repack && (
              <Field label={`${UNITS[form.unit][0]} per ${UNITS[form.recv][0]}`} suffix={UNITS[form.unit][0]}>
                <input className="input num" type="number" inputMode="decimal" placeholder="0" min={step} step={step} required value={form.pack} onChange={set('pack')} />
              </Field>
            )}
            {adding && (
              <>
                <Field label="Cost" prefix="৳" suffix={per(repack ? form.recv : form.unit)}>
                  <input className="input num" type="number" inputMode="decimal" placeholder="0" min="0" step="0.01" required={Number(form.qty) > 0} value={form.costPrice} onChange={set('costPrice')} />
                </Field>
                {Number(form.qty) > 0 && <Picker label="Paid by" value={form.method} onChange={(v) => setForm({ ...form, method: v })} options={METHODS.map(([value, label]) => ({ value, label }))} />}
                {Number(form.qty) > 0 && <Field label="Expiry"><input className="input num" type="date" value={form.expiry} onChange={set('expiry')} /></Field>}
              </>
            )}
          </div>
        </FormSection>}

        <FormSection icon={Banknote} title="Selling">
          <div className="grid grid-cols-2 gap-2">
            <Picker label="Sell unit" value={form.unit} disabled={unitLocked && adding}
                    onChange={(v) => setForm({ ...form, unit: v, recv: current ? form.recv : v, ...(!adding && unitLocked ? { pack: '', price: v === current.unit ? current.price ?? '' : '' } : {}) })}
                    options={Object.entries(UNIT_NAMES).map(([value, label]) => ({ value, label }))} />
            <Field label="Price" prefix="৳" suffix={per(current?.priceUnit && form.unit === current.unit ? current.priceUnit : form.unit)}>
              <input className="input num" type="number" inputMode="decimal" placeholder="0" min="0.01" step="0.01" required value={form.price} onChange={set('price')} />
            </Field>
          </div>
          {converting && (
            <Field label={`${UNITS[form.unit][0]} per ${UNITS[current.unit][0]}`} suffix={UNITS[form.unit][0]}>
              <input className="input num" type="number" inputMode="decimal" placeholder="0" min="0.001" step="0.001" required value={form.pack} onChange={set('pack')} />
            </Field>
          )}
          {converting && per1 > 0 && <p className="hint -mt-1.5 num">{qty(current.stock, current.unit)} becomes {qty(Number(current.stock) * per1, form.unit)}{current.costPrice != null && `, cost ${money(Number(current.costPrice) / per1)}${per(form.unit)}`}.</p>}
          {unitLocked && adding && <p className="hint -mt-1.5">Counted in {UNITS[current.unit][1]}. Change it in Edit.</p>}
        </FormSection>

        {!adding && (
          <FormSection icon={ImagePlus} title="Details">
            <DetailsFields value={det} onChange={setDet} onBusy={setSending} onError={setError} />
          </FormSection>
        )}

        <FormSection icon={MessageSquare} title="Note">
          <Field label={adding ? 'Note' : 'Reason'}>
            <input className="input" maxLength={200} autoComplete="off" required={!adding && !converting && current && amount !== Number(current.stock)}
                   placeholder={adding ? 'Invoice no…' : 'Damaged, recount…'} value={form.note} onChange={set('note')} />
          </Field>
          <details>
            <summary className="flex min-h-9 cursor-pointer items-center text-sm font-medium">More settings</summary>
            <div className="mt-2 space-y-3">
              <div className="grid grid-cols-2 gap-2">
                <Field label="Low stock at" suffix={UNITS[form.unit][1]}>
                  <input className="input num" type="number" inputMode="decimal" min="0" step={step} placeholder={String(LOW_STOCK)} value={form.reorderLevel} onChange={set('reorderLevel')} />
                </Field>
                <Field label="Origin">
                  <input className="input" maxLength={500} autoComplete="off" placeholder="Rajshahi…" value={form.sourceNote} onChange={set('sourceNote')} />
                </Field>
              </div>
              {current && (
                <button type="button" className="btn-danger w-full" onClick={() => onRemove(current)}>
                  <Trash2 className="size-4" aria-hidden /> Remove from shop
                </button>
              )}
            </div>
          </details>
        </FormSection>
      </form>
    </Drawer>
  )
}

function ProductRequests({ categories }) {
  const mine = useLoad(() => api('/api/product-requests/me'))
  const [form, setForm] = useState({ name: '', categoryId: '', note: '' })
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)
  const leaf = categories || []

  const submit = async (e) => {
    e.preventDefault()
    setError(null)
    setBusy(true)
    try {
      await api('/api/product-requests', { method: 'POST', body: { name: form.name, categoryId: form.categoryId ? Number(form.categoryId) : null, note: form.note.trim() || null } })
      setForm({ name: '', categoryId: '', note: '' })
      mine.reload()
    } catch (err) {
      setError(err)
    } finally {
      setBusy(false)
    }
  }

  return (
    <section aria-label="Product requests">
      <form onSubmit={submit} className="space-y-3">
        <Field label="Product">
          <input className="input" required maxLength={200} autoComplete="off" placeholder="Khejur Gur 500g…" value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} />
        </Field>
        <Picker label="Group" value={String(form.categoryId)} onChange={(v) => setForm({ ...form, categoryId: v })}
                options={[{ value: '', label: 'Not sure' }, ...leaf.map((c) => ({ value: String(c.id), label: c.name }))]} />
        <button className="btn w-full" disabled={busy}>{busy ? 'Sending…' : 'Send request'}</button>
      </form>
      <div className="mt-2"><ErrorMsg error={error || mine.error} /></div>
      {mine.data?.length > 0 && (
        <ul className="mt-3 divide-y divide-line border-t border-line text-sm">
          {mine.data.map((r) => (
            <li key={r.id} className="flex flex-wrap items-center gap-x-2 gap-y-0.5 py-2">
              <span className="font-medium">{r.name}</span>
              <span className={`badge ${r.status === 'PENDING' ? 'bg-white text-ink ring-1 ring-line' : r.status === 'APPROVED' ? 'bg-ink text-white' : 'bg-cotton text-muted ring-1 ring-line'}`}>
                {r.status === 'PENDING' ? 'Waiting' : r.status === 'APPROVED' ? 'Added' : 'Not accepted'}
              </span>
              {r.adminNote && <span className="w-full text-xs text-muted">{r.adminNote}</span>}
            </li>
          ))}
        </ul>
      )}
    </section>
  )
}

// ---------------------------------------------------------------- sales


// ---------------------------------------------------------------- shop

/** Public shop link sellers post on Facebook / WhatsApp. */
function ShopTab({ shop, onShopChange }) {

  return (
    <div className="space-y-5 [&_.panel]:mx-0 [&_.panel]:rounded-none [&_.panel]:border-0 [&_.panel]:p-0">
      <div className="space-y-5 divide-y divide-line">
        <ShopForm shop={shop} onSaved={onShopChange} />

      </div>
    </div>
  )
}
