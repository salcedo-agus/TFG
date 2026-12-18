module kepler_torus
  use constants
  implicit none

contains

  !---------------------------------------------------------------
  ! Suggested starting value: psi ~ (12 kappa)^(1/3) for small kappa,
  ! mirrored for kappa > pi/2.
  !---------------------------------------------------------------
  function psi_guess(kappa) result(psi0)
    real(dp), intent(in) :: kappa
    real(dp) :: psi0
    if (kappa <= 0.5d0*pi) then
      psi0 = (12.d0 * max(kappa, 0.d0))**(1.d0/3.d0)
    else
      psi0 = 2.d0*pi - (12.d0 * max(pi - kappa, 0.d0))**(1.d0/3.d0)
    end if
  end function psi_guess

  !---------------------------------------------------------------
  ! g(p) = p - sin(p), with a series for small p to avoid cancellation
  !---------------------------------------------------------------
  pure function p_minus_sin(p) result(g)
    real(dp), intent(in) :: p
    real(dp) :: g, p2
    if (abs(p) < 0.05d0) then
      p2 = p*p
      g = p*p2/6.d0 * (1.d0 - p2/20.d0 * (1.d0 - p2/42.d0 * (1.d0 - p2/72.d0)))
    else
      g = p - sin(p)
    end if
  end function p_minus_sin

  !---------------------------------------------------------------
  ! Solve  psi - sin(psi) = 2*kappa  for psi in [0, 2*pi]  (0 <= kappa <= pi)
  !
  !  IN : kappa   dimensionless volume V/(2 pi R r^2)
  !       tol     tolerance on the Newton step size |dpsi|
  !       psi0    initial value for psi
  !       maxit   maximum number of iterations
  !  OUT: psi     solution
  !       iter    iterations performed
  !       err     size of the last Newton step |dpsi|
  !       ierr    0 = converged, 1 = not converged, 2 = kappa out of range
  !---------------------------------------------------------------
  subroutine newton_psi(kappa, tol, psi0, maxit, psi, iter, err, ierr)
    real(dp), intent(in)  :: kappa, tol, psi0
    integer,  intent(in)  :: maxit
    real(dp), intent(out) :: psi, err
    integer,  intent(out) :: iter, ierr

    real(dp) :: target, p, pnew, f, fp
    logical  :: flip

    iter = 0
    err  = 0.d0
    ierr = 0

    ! Range checks and trivial end points
    if (kappa < 0.d0 .or. kappa > pi*(1.d0 + 1.0e-12)) then
      psi  = -1.d0
      ierr = 2
      return
    end if
    if (kappa == 0.d0) then
      psi = 0.d0
      return
    end if
    if (kappa >= pi) then
      psi = 2.d0*pi
      return
    end if

    ! Mirror to keep the iteration in [0, pi]
    flip = (kappa > 0.5d0*pi)
    if (flip) then
      target = 2.d0 * (pi - kappa)
      p      = 2.d0*pi - psi0
    else
      target = 2.d0 * kappa
      p      = psi0
    end if
    p = min(max(p, 1.0e-8), pi)       ! keep the start inside the valid range

    ierr = 1
    do iter = 1, maxit
      f  = p_minus_sin(p) - target
      fp = 2.d0 * sin(0.5d0*p)**2      ! = 1 - cos(p), accurate for small p
      pnew = p - f/fp

      ! Safeguard: stay inside (0, pi]
      if (pnew <= 0.0_dp) pnew = 0.5d0*p
      if (pnew >  pi)     pnew = 0.5d0*(p + pi)

      err = abs(pnew - p)
      p   = pnew
      if (err < tol) then
        ierr = 0
        exit
      end if
    end do
    if (ierr /= 0) iter = maxit

    if (flip) then
      psi = 2.d0*pi - p
    else
      psi = p
    end if
  end subroutine newton_psi

end module kepler_torus